
# User

自分専用の単語帳アプリを作りたいと思います。
PCまたはスマホのブラウザからアクセスします。
AWSを利用します。
Kubernetesの勉強を兼ねたいので、Kubernetesを利用したいです。他の複雑なサービスの勉強まではしたくないので、単一のEC2インスタンスにKubernetesをインストールする形でよいです。
URLを複雑にし、認証は不要です。

設計を考えてください。
設計にあたって必要な要件があれば私に質問してください

# AI

単語帳アプリの設計を考えました。まず、いくつか要件を確認させてください：

## 確認したい要件

1. **データの永続化**: 単語帳のデータはどこに保存しますか？
   - データベース（PostgreSQL、MySQL等）
   - ファイルベース（JSON、CSV等）

2. **機能要件**: どのような機能が必要ですか？
   - 単語帳の作成・編集・削除
   - 単語の追加・編集・削除
   - 学習機能（フラッシュカード表示、正解/不正解の記録）
   - 学習進捗の管理
   - その他の機能

3. **データ構造**: 単語帳にはどのような情報を保存しますか？
   - 単語（日本語・外国語）
   - 意味・説明
   - 例文
   - 画像
   - 学習履歴（正解率、最終学習日等）

## 提案する基本設計

### アーキテクチャ
- **EC2インスタンス**: t3.medium程度（Kubernetes用）
- **Kubernetes**: minikube または k3s（単一ノード構成）
- **フロントエンド**: React/Vue.js（SPA）
- **バックエンド**: Node.js/Express または Python/FastAPI
- **データベース**: PostgreSQL（Kubernetesポッド内）

### URL構造案
```
https://your-domain.com/flashcards/[ランダム文字列]/
例: https://your-domain.com/flashcards/a7b9c3d2e5f8/study
```

### Kubernetesリソース構成
- Frontend Pod（Nginx + 静的ファイル）
- Backend Pod（API サーバー）
- Database Pod（PostgreSQL）
- Service（各Pod間の通信）
- Ingress（外部アクセス）

上記の要件について教えていただけますか？


# User

データの永続化に関して、
S3に定期的にJSON形式でエクスポートできるようにしたいです。
アプリ動作時のDBはKubernetes内で管理できれば、なんでもよいです。

JSON形式でエクスポート・インポートできるようにしてください。

以下の機能が必要です。
- 単語の追加・編集・削除
- 学習機能（フラッシュカード表示、正解/不正解の記録）
- 学習進捗の管理

データ構造は、物理的な単語帳と同様に表裏ともに任意のテキストを保存できればよいです。テキストの中に特別なマーキングタグで音声再生する部分を指定できるようにしたいです。

表裏ともに画像を添付できるようにはしてください。なじみのない多国文化の単語には画像でイメージをつけたいためです。
外国語学習だけでなく、その他の学習にも汎用的に使えるようにしたいです。

学習履歴も保存するようにしてください。

アーキテクチャ、URL構造案、Kubernetesリソース構成は特にこだわりがないので提案の通りでよいです。


# AI

要件を理解しました。以下の詳細設計を提案します：

## データ構造設計

```json
{
  "flashcards": [
    {
      "id": "uuid",
      "front": {
        "text": "Hello [audio]world[/audio]",
        "image": "front_image.jpg"
      },
      "back": {
        "text": "こんにちは [audio]世界[/audio]",
        "image": "back_image.jpg"
      },
      "created_at": "2024-01-01T00:00:00Z",
      "updated_at": "2024-01-01T00:00:00Z"
    }
  ],
  "study_history": [
    {
      "flashcard_id": "uuid",
      "studied_at": "2024-01-01T00:00:00Z",
      "result": "correct|incorrect",
      "response_time_ms": 3000
    }
  ],
  "metadata": {
    "export_timestamp": "2024-01-01T00:00:00Z",
    "total_cards": 100,
    "total_studies": 500
  }
}
```

## 技術スタック詳細

- **Frontend**: React + TypeScript
- **Backend**: Node.js + Express + TypeScript
- **Database**: PostgreSQL（Kubernetes内）
- **File Storage**: MinIO（S3互換、Kubernetes内）
- **Audio**: Web Speech API（ブラウザ内蔵）

## API設計

```
GET    /api/flashcards           # 全カード取得
POST   /api/flashcards           # カード作成
PUT    /api/flashcards/:id       # カード更新
DELETE /api/flashcards/:id       # カード削除
POST   /api/flashcards/:id/study # 学習記録
GET    /api/export               # JSONエクスポート
POST   /api/import               # JSONインポート
POST   /api/sync-s3              # S3同期
```

## Kubernetesマニフェスト構成

1. **PostgreSQL**: StatefulSet + PVC
2. **MinIO**: Deployment + PVC（画像保存用）
3. **Backend**: Deployment + Service
4. **Frontend**: Deployment + Service
5. **Nginx Ingress**: 外部アクセス
6. **CronJob**: S3自動同期（日次）

## 音声機能

- `[audio]テキスト[/audio]`タグで音声再生範囲を指定
- フロントエンドでWeb Speech APIを使用して音声合成
- 言語自動検出または手動設定

この設計で実装を進めてよろしいでしょうか？


# User

画像はS3に保存します。S3のキーを flashcards/image_uuid.png のようにして保存してください。

result は、 "Again", "Hard", "Good" の3段階にしてください。

テキストの中のマーキングは音声だけでなく、表示するときの自体も影響するので、単語や文の単位で言語タグを指定できるようにしたいです。
マーキングの記法はスマホからも入力しやすいよう以下のように考えていますが、いかがでしょうか？

表示用言語タグ //ko 안녕하세요//
音声用言語タグ //a ko 안녕하세요//

言語コードはBCP 47にこだわらず、入力しやすいよう以下の通りにします。

日本語 ja
Englsih en
한국어 ko
中文 zh
台湾繁体字 tw


# AI

修正を反映して設計を更新します。提案のマーキング記法は非常に良いアイデアです！

## 更新されたデータ構造

```json
{
  "flashcards": [
    {
      "id": "uuid",
      "front": {
        "text": "Hello //en world//, //ko 안녕하세요//! //a en Listen to this//",
        "image_s3_key": "flashcards/image_12345.png"
      },
      "back": {
        "text": "//ja こんにちは// //a ja 世界//",
        "image_s3_key": "flashcards/image_67890.png"
      },
      "created_at": "2024-01-01T00:00:00Z",
      "updated_at": "2024-01-01T00:00:00Z"
    }
  ],
  "study_history": [
    {
      "flashcard_id": "uuid",
      "studied_at": "2024-01-01T00:00:00Z",
      "result": "Again|Hard|Good",
      "response_time_ms": 3000
    }
  ]
}
```

## マーキング記法の処理

### パース用正規表現
```javascript
// 表示用言語タグ: //言語コード テキスト//
const displayLangRegex = /\/\/([a-z]{2})\s+([^\/]+)\/\//g;

// 音声用言語タグ: //a 言語コード テキスト//
const audioLangRegex = /\/\/a\s+([a-z]{2})\s+([^\/]+)\/\//g;
```

### CSS適用例
```css
.text-ja { font-family: 'Noto Sans CJK JP', sans-serif; }
.text-en { font-family: 'Inter', sans-serif; }
.text-ko { font-family: 'Noto Sans CJK KR', sans-serif; }
.text-zh { font-family: 'Noto Sans CJK SC', sans-serif; }
.text-tw { font-family: 'Noto Sans CJK TC', sans-serif; }
```

## 更新されたAPI設計

```
POST   /api/images              # 画像アップロード→S3保存
GET    /api/images/:key          # S3画像のプロキシ取得
POST   /api/flashcards/:id/study # 学習記録 {result: "Again|Hard|Good"}
```

## 言語別音声合成設定

```javascript
const langSettings = {
  ja: { lang: 'ja-JP', rate: 0.8 },
  en: { lang: 'en-US', rate: 1.0 },
  ko: { lang: 'ko-KR', rate: 0.9 },
  zh: { lang: 'zh-CN', rate: 0.8 },
  tw: { lang: 'zh-TW', rate: 0.8 }
};
```

この修正で実装を開始してよろしいでしょうか？


# User

JSONのデータ構造はインポート・エクスポート時の構造となります。
study_history はflashcardsとは別にするのではなく、単語ごとに中に含めてください。

そして、JSONのデータ構造とは別にPostgreSQLのテーブル設計もお願いします。


# AI

理解しました。インポート・エクスポート用のJSON構造とPostgreSQLテーブル設計を分けて提案します。

## インポート・エクスポート用JSON構造

```json
{
  "flashcards": [
    {
      "id": "uuid",
      "front": {
        "text": "Hello //en world//, //ko 안녕하세요//! //a en Listen to this//",
        "image_s3_key": "flashcards/image_12345.png"
      },
      "back": {
        "text": "//ja こんにちは// //a ja 世界//",
        "image_s3_key": "flashcards/image_67890.png"
      },
      "study_history": [
        {
          "studied_at": "2024-01-01T00:00:00Z",
          "result": "Again",
          "response_time_ms": 3000
        },
        {
          "studied_at": "2024-01-02T00:00:00Z",
          "result": "Good",
          "response_time_ms": 2500
        }
      ],
      "created_at": "2024-01-01T00:00:00Z",
      "updated_at": "2024-01-01T00:00:00Z"
    }
  ],
  "metadata": {
    "export_timestamp": "2024-01-01T00:00:00Z",
    "total_cards": 100,
    "total_studies": 500
  }
}
```

## PostgreSQLテーブル設計

```sql
-- 単語帳テーブル
CREATE TABLE flashcards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    front_text TEXT NOT NULL,
    front_image_s3_key VARCHAR(255),
    back_text TEXT NOT NULL,
    back_image_s3_key VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 学習履歴テーブル
CREATE TABLE study_history (
    id BIGSERIAL PRIMARY KEY,
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    studied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    result VARCHAR(10) NOT NULL CHECK (result IN ('Again', 'Hard', 'Good')),
    response_time_ms INTEGER,
    INDEX idx_flashcard_studied (flashcard_id, studied_at)
);

-- 更新日時の自動更新トリガー
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_flashcards_updated_at
    BEFORE UPDATE ON flashcards
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

この設計で進めてよろしいでしょうか？


# User

各単語（カード）にはタグ付けをできるようにしてください。JSONとテーブル設計の両方で対応をお願いします。


# AI

タグ機能を追加します。以下の設計を提案します：

## 更新されたインポート・エクスポート用JSON構造

```json
{
  "flashcards": [
    {
      "id": "uuid",
      "front": {
        "text": "Hello //en world//, //ko 안녕하세요//! //a en Listen to this//",
        "image_s3_key": "flashcards/image_12345.png"
      },
      "back": {
        "text": "//ja こんにちは// //a ja 世界//",
        "image_s3_key": "flashcards/image_67890.png"
      },
      "tags": ["basic", "greeting", "korean", "beginner"],
      "study_history": [
        {
          "studied_at": "2024-01-01T00:00:00Z",
          "result": "Again",
          "response_time_ms": 3000
        },
        {
          "studied_at": "2024-01-02T00:00:00Z",
          "result": "Good",
          "response_time_ms": 2500
        }
      ],
      "created_at": "2024-01-01T00:00:00Z",
      "updated_at": "2024-01-01T00:00:00Z"
    }
  ],
  "metadata": {
    "export_timestamp": "2024-01-01T00:00:00Z",
    "total_cards": 100,
    "total_studies": 500,
    "all_tags": ["basic", "greeting", "korean", "beginner", "intermediate", "advanced"]
  }
}
```

## 更新されたPostgreSQLテーブル設計

```sql
-- 単語帳テーブル
CREATE TABLE flashcards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    front_text TEXT NOT NULL,
    front_image_s3_key VARCHAR(255),
    back_text TEXT NOT NULL,
    back_image_s3_key VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- タグテーブル
CREATE TABLE tags (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 単語帳とタグの中間テーブル（多対多関係）
CREATE TABLE flashcard_tags (
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    PRIMARY KEY (flashcard_id, tag_id)
);

-- 学習履歴テーブル
CREATE TABLE study_history (
    id BIGSERIAL PRIMARY KEY,
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    studied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    result VARCHAR(10) NOT NULL CHECK (result IN ('Again', 'Hard', 'Good')),
    response_time_ms INTEGER
);

-- インデックス
CREATE INDEX idx_flashcard_studied ON study_history(flashcard_id, studied_at);
CREATE INDEX idx_flashcard_tags_flashcard ON flashcard_tags(flashcard_id);
CREATE INDEX idx_flashcard_tags_tag ON flashcard_tags(tag_id);
CREATE INDEX idx_tags_name ON tags(name);

-- 更新日時の自動更新トリガー
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_flashcards_updated_at
    BEFORE UPDATE ON flashcards
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

## 追加API設計

```
GET    /api/tags                    # 全タグ取得
POST   /api/tags                    # タグ作成
GET    /api/flashcards?tags=tag1,tag2  # タグでフィルタリング
PUT    /api/flashcards/:id/tags     # カードのタグ更新
```

この設計により、タグを使った効率的な学習管理が可能になります。いかがでしょうか？


# User

「カードの削除」を実行したときに削除フラグを立てるようにしてください。物理削除はしないようにお願いします。


# AI

承知しました。カードの論理削除（ソフトデリート）を実装します。以下のように設計を修正します。

## 更新されたPostgreSQLテーブル設計

```sql
-- 単語帳テーブル（削除フラグ追加）
CREATE TABLE flashcards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    front_text TEXT NOT NULL,
    front_image_s3_key VARCHAR(255),
    back_text TEXT NOT NULL,
    back_image_s3_key VARCHAR(255),
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- タグテーブル（削除フラグ追加）
CREATE TABLE tags (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    is_deleted BOOLEAN DEFAULT FALSE,
    deleted_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 単語帳とタグの中間テーブル
CREATE TABLE flashcard_tags (
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    PRIMARY KEY (flashcard_id, tag_id)
);

-- 学習履歴テーブル
CREATE TABLE study_history (
    id BIGSERIAL PRIMARY KEY,
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    studied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    result VARCHAR(10) NOT NULL CHECK (result IN ('Again', 'Hard', 'Good')),
    response_time_ms INTEGER
);

-- インデックス（削除フラグ対応）
CREATE INDEX idx_flashcards_not_deleted ON flashcards(id) WHERE is_deleted = FALSE;
CREATE INDEX idx_tags_not_deleted ON tags(id) WHERE is_deleted = FALSE;
CREATE INDEX idx_flashcard_studied ON study_history(flashcard_id, studied_at);
CREATE INDEX idx_flashcard_tags_flashcard ON flashcard_tags(flashcard_id);
CREATE INDEX idx_flashcard_tags_tag ON flashcard_tags(tag_id);
```

## 更新されたAPI設計

```
DELETE /api/flashcards/:id    # 論理削除（is_deleted = true）
POST   /api/flashcards/:id/restore  # 削除の取り消し
GET    /api/flashcards/deleted      # 削除済みカード一覧
DELETE /api/flashcards/:id/permanent # 物理削除（管理者用）
```

## SQLクエリ例

```sql
-- 通常の取得（削除されていないもののみ）
SELECT * FROM flashcards WHERE is_deleted = FALSE;

-- 論理削除の実行
UPDATE flashcards
SET is_deleted = TRUE, deleted_at = NOW(), updated_at = NOW()
WHERE id = $1;

-- 削除の取り消し
UPDATE flashcards
SET is_deleted = FALSE, deleted_at = NULL, updated_at = NOW()
WHERE id = $1;
```

## エクスポート時の扱い

JSONエクスポート時は削除されていないカードのみを出力します：

```json
{
  "flashcards": [
    // is_deleted = FALSE のカードのみ
  ],
  "metadata": {
    "export_timestamp": "2024-01-01T00:00:00Z",
    "total_cards": 100,  // 削除されていないカードの数
    "deleted_cards": 5   // 削除済みカードの数（参考）
  }
}
```

この設計により、誤削除からの復旧が可能になり、データの安全性が向上します。


# User

flashcards, tags テーブルでは deleted_at がNULL出ない場合を削除済みとして扱い、
is_deleted カラムは廃止してください。


# AI

承知しました。`is_deleted`カラムを廃止し、`deleted_at`のNULL/非NULLで削除状態を判定するよう設計を修正します。

## 修正されたPostgreSQLテーブル設計

```sql
-- 単語帳テーブル（deleted_atのみで削除管理）
CREATE TABLE flashcards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    front_text TEXT NOT NULL,
    front_image_s3_key VARCHAR(255),
    back_text TEXT NOT NULL,
    back_image_s3_key VARCHAR(255),
    deleted_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- タグテーブル（deleted_atのみで削除管理）
CREATE TABLE tags (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    deleted_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 単語帳とタグの中間テーブル
CREATE TABLE flashcard_tags (
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    PRIMARY KEY (flashcard_id, tag_id)
);

-- 学習履歴テーブル
CREATE TABLE study_history (
    id BIGSERIAL PRIMARY KEY,
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    studied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    result VARCHAR(10) NOT NULL CHECK (result IN ('Again', 'Hard', 'Good')),
    response_time_ms INTEGER
);

-- インデックス（deleted_at対応）
CREATE INDEX idx_flashcards_not_deleted ON flashcards(id) WHERE deleted_at IS NULL;
CREATE INDEX idx_tags_not_deleted ON tags(id) WHERE deleted_at IS NULL;
CREATE INDEX idx_flashcard_studied ON study_history(flashcard_id, studied_at);
CREATE INDEX idx_flashcard_tags_flashcard ON flashcard_tags(flashcard_id);
CREATE INDEX idx_flashcard_tags_tag ON flashcard_tags(tag_id);
```

## 修正されたSQLクエリ例

```sql
-- 通常の取得（削除されていないもののみ）
SELECT * FROM flashcards WHERE deleted_at IS NULL;

-- 削除されたカードも含む取得
SELECT * FROM flashcards;

-- 論理削除の実行
UPDATE flashcards
SET deleted_at = NOW(), updated_at = NOW()
WHERE id = $1;

-- 削除の取り消し
UPDATE flashcards
SET deleted_at = NULL, updated_at = NOW()
WHERE id = $1;

-- タグの論理削除（使用されていない場合のみ）
UPDATE tags
SET deleted_at = NOW()
WHERE id = $1
AND NOT EXISTS (
    SELECT 1 FROM flashcard_tags ft
    JOIN flashcards f ON ft.flashcard_id = f.id
    WHERE ft.tag_id = $1 AND f.deleted_at IS NULL
);
```

この設計により、削除状態の管理がシンプルになり、`deleted_at IS NULL`で有効なレコード、`deleted_at IS NOT NULL`で削除済みレコードを明確に区別できます。


# User

やっぱり論理削除はしないことにし、物理削除もしないことにし、データは全て保持することにします。 `deleted_at` カラムも廃止してください。

その代わりにカード作成時にデフォルトでタグ "active" を付与し、カードを削除したいときはタグ "active" を外すことで、削除済み扱いにしてください。


# AI

承知しました。データを全て保持し、"active"タグで削除状態を管理する設計に変更します。

## 修正されたPostgreSQLテーブル設計

```sql
-- 単語帳テーブル（deleted_atカラム削除）
CREATE TABLE flashcards (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    front_text TEXT NOT NULL,
    front_image_s3_key VARCHAR(255),
    back_text TEXT NOT NULL,
    back_image_s3_key VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- タグテーブル（deleted_atカラム削除）
CREATE TABLE tags (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 単語帳とタグの中間テーブル
CREATE TABLE flashcard_tags (
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
    PRIMARY KEY (flashcard_id, tag_id)
);

-- 学習履歴テーブル
CREATE TABLE study_history (
    id BIGSERIAL PRIMARY KEY,
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    studied_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    result VARCHAR(10) NOT NULL CHECK (result IN ('Again', 'Hard', 'Good')),
    response_time_ms INTEGER
);

-- インデックス
CREATE INDEX idx_flashcard_studied ON study_history(flashcard_id, studied_at);
CREATE INDEX idx_flashcard_tags_flashcard ON flashcard_tags(flashcard_id);
CREATE INDEX idx_flashcard_tags_tag ON flashcard_tags(tag_id);
CREATE INDEX idx_tags_name ON tags(name);

-- 更新日時の自動更新トリガー
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_flashcards_updated_at
    BEFORE UPDATE ON flashcards
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- "active"タグを事前に作成
INSERT INTO tags (name) VALUES ('active');
```

## 修正されたSQLクエリ例

```sql
-- 有効なカード取得（"active"タグがついているもの）
SELECT f.* FROM flashcards f
JOIN flashcard_tags ft ON f.id = ft.flashcard_id
JOIN tags t ON ft.tag_id = t.id
WHERE t.name = 'active';

-- 削除済みカード取得（"active"タグがついていないもの）
SELECT f.* FROM flashcards f
WHERE NOT EXISTS (
    SELECT 1 FROM flashcard_tags ft
    JOIN tags t ON ft.tag_id = t.id
    WHERE ft.flashcard_id = f.id AND t.name = 'active'
);

-- カード作成時に"active"タグを自動付与
WITH new_card AS (
    INSERT INTO flashcards (front_text, back_text)
    VALUES ($1, $2)
    RETURNING id
),
active_tag AS (
    SELECT id FROM tags WHERE name = 'active'
)
INSERT INTO flashcard_tags (flashcard_id, tag_id)
SELECT new_card.id, active_tag.id
FROM new_card, active_tag;

-- カード削除（"active"タグを除去）
DELETE FROM flashcard_tags
WHERE flashcard_id = $1
AND tag_id = (SELECT id FROM tags WHERE name = 'active');

-- カード復活（"active"タグを付与）
INSERT INTO flashcard_tags (flashcard_id, tag_id)
SELECT $1, id FROM tags WHERE name = 'active'
ON CONFLICT DO NOTHING;
```

## 修正されたJSON構造

```json
{
  "flashcards": [
    {
      "id": "uuid",
      "front": {
        "text": "Hello //en world//, //ko 안녕하세요//",
        "image_s3_key": "flashcards/image_12345.png"
      },
      "back": {
        "text": "//ja こんにちは// //a ja 世界//",
        "image_s3_key": "flashcards/image_67890.png"
      },
      "tags": ["active", "basic", "greeting"],
      "study_history": [
        {
          "studied_at": "2024-01-01T00:00:00Z",
          "result": "Good",
          "response_time_ms": 2500
        }
      ],
      "created_at": "2024-01-01T00:00:00Z",
      "updated_at": "2024-01-01T00:00:00Z"
    }
  ]
}
```

この設計により、データの完全保持と"active"タグによる柔軟な状態管理が可能になります。

