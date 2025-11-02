# インポート・エクスポート用JSON構造

## データ構造

### flashcards配列

各フラッシュカードは以下の構造を持ちます：

```json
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
  "tags": ["active", "basic", "greeting", "korean", "beginner"],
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
```

### metadata

エクスポート全体のメタデータ：

```json
{
  "export_timestamp": "2024-01-01T00:00:00Z",
  "total_cards": 100,
  "total_studies": 500,
  "all_tags": ["active", "basic", "greeting", "korean", "beginner", "intermediate", "advanced"]
}
```

## 仕様説明

### 多言語マーキング記法

- **表示言語**: `//ko 안녕하세요//`
- **音声言語**: `//a ko 안녕하세요//`

#### 対応言語

| コード | 言語 |
|--------|------|
| ja | 日本語 |
| en | English |
| ko | 한국어 |
| zh | 中文 |
| tw | 台湾繁体字 |

### 学習結果

3段階評価システム：

- **Again**: もう一度
- **Hard**: 難しい
- **Good**: 良い

### 削除管理

- "active"タグの有無で削除状態を管理
- "active"タグを除去することで論理削除
- データは物理削除されず全て保持

### S3画像保存形式

- **パス形式**: `flashcards/image_uuid.png`
- UUIDベースのファイル名で一意性を保証