# API設計

## 概要

本文書はFlashcardsアプリケーションのバックエンドAPIの設計仕様です。全てのエンドポイントは`/api`プレフィックスを持ちます。

## 認証

現バージョンでは認証機能は実装しません（将来的な拡張を想定）。

## データ形式

- リクエスト/レスポンスともにJSON形式
- Content-Type: `application/json`
- 文字エンコーディング: UTF-8

## エラーレスポンス

全てのエラーは以下の形式で返却されます：

```json
{
  "error": {
    "code": "ERROR_CODE",
    "message": "エラーメッセージ"
  }
}
```

---

## カード管理API

### 1. カード一覧取得

**エンドポイント**: `GET /api/cards`

**説明**: activeタグが付与されたカード一覧を取得します。

**クエリパラメータ**:
- `page` (optional): ページ番号（デフォルト: 1）
- `limit` (optional): 1ページあたりの件数（デフォルト: 20）
- `sort` (optional): ソート項目（`created_at`, `updated_at`, `front_text`）
- `order` (optional): ソート順（`asc`, `desc`）
- `tag` (optional): タグ名によるフィルタ

**レスポンス例**:
```json
{
  "cards": [
    {
      "id": "uuid",
      "front": {
        "text": "質問文",
        "image_key": "uuid"
      },
      "back": {
        "text": "回答文",
        "image_key": "uuid"
      },
      "tags": ["active", "tag1", "tag2"],
      "created_at": "2025-01-01T00:00:00Z",
      "updated_at": "2025-01-01T00:00:00Z"
    }
  ],
  "pagination": {
    "current_page": 1,
    "total_pages": 10,
    "total_items": 200,
    "items_per_page": 20
  }
}
```

### 2. カード詳細取得

**エンドポイント**: `GET /api/cards/:id`

**説明**: 指定されたIDのカード詳細を取得します。

**レスポンス例**:
```json
{
  "id": "uuid",
  "front": {
    "text": "質問文",
    "image_key": "uuid"
  },
  "back": {
    "text": "回答文",
    "image_key": "uuid"
  },
  "tags": ["active", "tag1"],
  "created_at": "2025-01-01T00:00:00Z",
  "updated_at": "2025-01-01T00:00:00Z"
}
```

### 3. 次の学習カード自動選択

**エンドポイント**: `GET /api/cards/auto`

**説明**: FSRSアルゴリズムに基づいて次に学習すべきカードを自動選択します。

**レスポンス**: カード詳細と同じ形式

### 4. カード作成

**エンドポイント**: `POST /api/cards`

**説明**: 新しいカードを作成します。自動的にactiveタグが付与されます。

**リクエストボディ**:
```json
{
  "front": {
    "text": "質問文",
    "image_key": "uuid (optional)"
  },
  "back": {
    "text": "回答文",
    "image_key": "uuid (optional)"
  },
  "tags": ["tag1", "tag2"]
}
```

**レスポンス**: 作成されたカード詳細

### 5. カード更新

**エンドポイント**: `PUT /api/cards/:id`

**説明**: 既存カードを更新します。

**リクエストボディ**: カード作成と同じ

**レスポンス**: 更新されたカード詳細

### 6. カード削除

**エンドポイント**: `DELETE /api/cards/:id`

**説明**: カードからactiveタグを除去（論理削除）します。

**レスポンス**:
```json
{
  "message": "Card deleted successfully"
}
```

---

## タグ管理API

### 1. タグ一覧取得

**エンドポイント**: `GET /api/tags`

**説明**: システム内の全タグ一覧を取得します。

**レスポンス例**:
```json
{
  "tags": [
    {
      "name": "active",
      "card_count": 150
    },
    {
      "name": "programming",
      "card_count": 42
    }
  ]
}
```

### 2. タグ作成

**エンドポイント**: `POST /api/tags`

**説明**: 新しいタグを作成します。

**リクエストボディ**:
```json
{
  "name": "new-tag"
}
```

**レスポンス**:
```json
{
  "name": "new-tag",
  "card_count": 0
}
```

### 3. カードのタグ更新

**エンドポイント**: `PUT /api/cards/:id/tags`

**説明**: カードに紐づくタグを更新します。activeタグは常に保持されます。

**リクエストボディ**:
```json
{
  "tags": ["tag1", "tag2"]
}
```

**レスポンス**: 更新されたカード詳細

---

## 学習機能API

### 1. 学習記録保存

**エンドポイント**: `POST /api/study`

**説明**: カードの学習結果を記録します。

**リクエストボディ**:
```json
{
  "card_id": "uuid",
  "result": "Again | Hard | Good",
  "response_time_ms": 5000
}
```

**レスポンス**:
```json
{
  "message": "Study record saved",
  "next_review_at": "2025-01-05T00:00:00Z"
}
```

### 2. 学習履歴取得

**エンドポイント**: `GET /api/study/history`

**説明**: 最近の学習履歴を取得します。

**クエリパラメータ**:
- `limit` (optional): 取得件数（デフォルト: 10）

**レスポンス例**:
```json
{
  "history": [
    {
      "id": "uuid",
      "card_id": "uuid",
      "result": "Good",
      "response_time_ms": 5000,
      "studied_at": "2025-01-01T10:00:00Z"
    }
  ]
}
```

### 3. 統計情報取得

**エンドポイント**: `GET /api/study/stats`

**説明**: 学習統計情報を取得します。

**レスポンス例**:
```json
{
  "total_cards": 150,
  "studied_today": 25,
  "cards_due_today": 10,
  "average_response_time_ms": 4500
}
```

---

## 検索API

### 1. カード検索

**エンドポイント**: `GET /api/search`

**説明**: キーワードとタグでactiveカードを検索します。

**クエリパラメータ**:
- `q` (optional): 検索キーワード（front.text, back.textで検索）
- `tag` (optional): タグ名フィルタ
- `page` (optional): ページ番号
- `limit` (optional): 1ページあたりの件数
- `sort` (optional): ソート項目
- `order` (optional): ソート順

**レスポンス**: カード一覧取得と同じ形式

---

## 画像管理API

### 1. 画像アップロード

**エンドポイント**: `POST /api/images`

**説明**: 画像をS3にアップロードします。画像はCloudFront経由で配信されます。

**リクエスト**: multipart/form-data
- `image`: 画像ファイル（JPEG, PNG, GIF）

**レスポンス**:
```json
{
  "image_key": "uuid",
  "url": "https://[cloudfront-domain]/flashcards/image_[uuid].png"
}
```

**注意**: 画像URLはCloudFront経由で公開されるため、追加の認証は不要です。

---

## インポート・エクスポートAPI

### 1. カードインポート

**エンドポイント**: `POST /api/import`

**説明**: JSON形式でカードを一括インポートします。

**リクエストボディ**:
```json
{
  "cards": [
    {
      "front": {
        "text": "質問文",
        "image_key": "uuid (optional)"
      },
      "back": {
        "text": "回答文",
        "image_key": "uuid (optional)"
      },
      "tags": ["tag1"]
    }
  ]
}
```

**レスポンス**:
```json
{
  "imported_count": 10,
  "failed_count": 0
}
```

### 2. カードエクスポート

**エンドポイント**: `GET /api/export`

**説明**: activeタグ付きカードをJSON形式でエクスポートします。

**クエリパラメータ**:
- `tag` (optional): 特定タグのみエクスポート

**レスポンス例**:
```json
{
  "cards": [
    {
      "id": "uuid",
      "front": {
        "text": "質問文",
        "image_key": "uuid"
      },
      "back": {
        "text": "回答文",
        "image_key": "uuid"
      },
      "tags": ["active", "tag1"],
      "study_history": [
        {
          "studied_at": "2025-01-01T00:00:00Z",
          "result": "Good",
          "response_time_ms": 2500
        }
      ],
      "created_at": "2025-01-01T00:00:00Z",
      "updated_at": "2025-01-01T00:00:00Z"
    }
  ],
  "metadata": {
    "export_timestamp": "2025-01-01T00:00:00Z",
    "total_cards": 100,
    "all_tags": ["active", "tag1", "tag2"]
  }
}
```

---

## 実装上の注意事項

1. **activeタグフィルタ**: カード一覧、検索、エクスポートでは必ずactiveタグ付きカードのみを対象とする
2. **画像URL**: データベースには画像キー（UUID）のみ保存し、CloudFront URLはフロントエンドで生成（パターン: `https://[cloudfront-domain]/flashcards/image_[uuid].png`）
3. **FSRS計算**: 学習記録保存時にFSRSアルゴリズムで次回復習日を計算
4. **トランザクション**: カード作成・更新時はタグの追加・削除も含めてトランザクション処理
5. **バリデーション**: front.textは必須、back.textは空文字列可（画像のみの場合）
6. **ネスト構造**: すべてのカードデータは`front`/`back`のネスト構造を使用（`json-data-structure.md`に準拠）
