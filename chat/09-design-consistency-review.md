# Developer

`design/**.md` の中をよく読んで、相互に矛盾する記述がないかどうかよくチェックしてください


# AI

`design/**.md` を詳細に確認した結果、以下の一貫性の問題を発見しました：

## 矛盾・不整合の箇所

### 1. インフラ仕様の重複記述

**問題**: `aws-infrastructure.md` と `kubernetes-minikube.md` で同じKubernetes構成を重複記述

#### 重複内容
- **Pods構成**: 両ファイルで同じPod仕様（Frontend, Backend, Database）
- **Services設定**: 同じポート番号、タイプ設定
- **リソース制限**: 同じCPU/Memory値

#### 推奨対応
- `aws-infrastructure.md`: AWSリソース（EC2, CloudFront, S3）のみに集約
- `kubernetes-minikube.md`: Kubernetes詳細は単独で管理

### 2. URL設計の不整合

**問題**: 画面設計とインフラ設計でURL表記が異なる

#### 具体例
- **`aws-infrastructure.md`**: `/x9k2m7n8/cards/auto` （ランダムベースパス含む）
- **`screen/*.md`**: `/cards/auto` （ベースパスなし）

#### 影響範囲
- `screen/home.md`: Line 69
- `screen/card-edit.md`: Lines 112-122
- `screen/study.md`: Lines 120-127
- `screen/search-results.md`: Lines 87-101

### 3. データ構造の不一致

**問題**: 削除管理方式の記述が一部不明確

#### 詳細
- **`json-data-structure.md`**: "active"タグで削除管理と明記 (Lines 78-80)
- **画面設計**: 削除機能の具体的な実装記述なし

## 整合性は取れている箇所

### ✅ Kubernetes構成
- 3-Pod構成（Frontend, Backend, Database）は全ファイルで一致
- ポート設定（80, 3000, 5432）は統一
- NodePort 30080 の使用は一貫

### ✅ 学習システム
- 3段階評価（Again, Hard, Good）は統一
- 画面遷移フローは論理的に整合

### ✅ 技術スタック
- React + Express + PostgreSQL + Nginx構成で統一
- S3での画像保存方式は一致

## 修正提案

### 優先度 高
1. **URL設計統一**: 全画面設計ドキュメントにランダムベースパス表記を追加
2. **インフラ記述分離**: 重複したKubernetes設定を整理

### 優先度 中
3. **削除機能詳細**: 画面設計に"active"タグ管理の削除UI追加

設計書間での主要な矛盾は少なく、全体的には整合性が保たれています。


# Developer

Kubernetesに関する記述は `design/kubernetes-minikube.md` に集約し、`design/aws-infrastructure.md` からは削除してください。

URL設計に関して、 random base path の有無に関する差異は気にしないことにします。 random base path はインフラ側の設定であり、画面設計には影響しないためです。

削除管理方式に関しては、タグで管理しますが、画面設計上は 'active' タグを特別扱いしてください。つまり active タグが付いているカードのみを画面に表示し、 active タグが外されたカードは画面上から完全に見えなくなるようにしてください。検索条件にも明示的にactiveタグの指定は不要です。


# AI

了解しました。指摘された修正を実行します。

## 実行する修正

### 1. Kubernetes記述の集約
`design/aws-infrastructure.md` からKubernetes関連記述を削除し、`design/kubernetes-minikube.md` に集約

### 2. 'active'タグの特別扱い
画面設計に以下の暗黙的な仕様を追加：
- 全画面で'active'タグ付きカードのみ表示
- 'active'タグなしカードは完全に非表示
- 検索・フィルターでも自動的に'active'カード限定

## 修正対象ファイル

1. **`design/aws-infrastructure.md`**: Kubernetes構成セクション削除
2. **`design/screen/*.md`**: 'active'タグフィルタリング仕様を追加

これにより設計書間の重複を解消し、削除管理の動作を明確化します。
