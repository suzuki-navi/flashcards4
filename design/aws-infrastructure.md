# AWSインフラ設計ドキュメント

## 概要

個人利用の単語帳アプリケーション用AWSインフラ設計。Kubernetesの学習を兼ねた単一EC2インスタンス上でのminikube構成。

## アーキテクチャ図

```
Internet
    ↓
CloudFront Distribution (ランダムドメイン)
    ↓
EC2 Instance (Elastic IP)
    ↓
minikube (Single Node Kubernetes)
    ↓
Application Pods
```

## インフラ構成

### EC2インスタンス
- **インスタンスタイプ**: t3.small (1 vCPU, 2GB RAM)
- **OS**: Ubuntu 24.04 LTS
- **ストレージ**: 20GB gp3
- **ネットワーク**: Elastic IP割り当て
- **セキュリティグループ**:
  - SSH (22): 管理者IPのみ
  - HTTP (80): CloudFrontオリジンのみ
  - HTTPS (443): CloudFrontオリジンのみ
  - NodePort (30000-32767): CloudFrontオリジンのみ

### CloudFront Distribution
- **オリジン**: EC2 Elastic IP + NodePortポート (例: 52.199.123.45:30080)
- **ドメイン**: 自動生成ランダムドメイン (`d1a2b3c4d5e6f7.cloudfront.net`)
- **価格クラス**: Price Class 100（アジア太平洋のみ）
- **デフォルトルートオブジェクト**: 設定なし（SPAは動的処理）

#### キャッシュ動作（Behaviors）
1. **APIパス** (`/*/api/*`)
   - オリジンリクエストポリシー: なし
   - キャッシュポリシー: CachingDisabled
   - レスポンスヘッダーポリシー: CORS-With-Preflight
   - クエリ文字列転送: All（APIパラメータ用）

2. **静的リソース** (`/*/static/*`)
   - オリジンリクエストポリシー: なし
   - キャッシュポリシー: CachingOptimized
   - TTL: 31536000秒（1年）
   - 圧縮: 有効

3. **SPAルーティング** (`/*` - デフォルト)
   - オリジンリクエストポリシー: なし
   - キャッシュポリシー: CachingDisabled
   - カスタムエラーレスポンス: 404 → 200 (index.html)
   - クエリ文字列転送: All（SPAルーティング用）

#### セキュリティ設定
- **HTTPS設定**: Redirect HTTP to HTTPS
- **最小SSL/TLSバージョン**: TLSv1.2
- **圧縮**: Yes (text/*, application/javascript, application/json)

### S3バケット
- **用途**: 画像保存、JSONバックアップ
- **バケット名**: `flashcards-app-[random-string]`
- **アクセス制御**: プライベート、EC2からのみアクセス可能
- **画像パス**: `flashcards/image_[uuid].png`

## URL設計

### 基本構造
```
https://[cloudfront-id].cloudfront.net/[random-base-path]/[screen]
```

### 実例
```
ベースURL: https://d1a2b3c4d5e6f7.cloudfront.net/x9k2m7n8/

画面URL:
- ホーム: /x9k2m7n8/
- 学習（自動選択）: /x9k2m7n8/cards/auto
- 学習（特定カード）: /x9k2m7n8/cards/{card_id}
- カード編集: /x9k2m7n8/cards/{card_id}/edit
- カード新規作成: /x9k2m7n8/cards/new
- 検索結果: /x9k2m7n8/search?q={keyword}&tag={tag}
```

### URL詳細仕様

#### ホーム画面
- `/` - メイン画面（統計、検索、学習開始）

#### 学習画面
- `/cards/auto` - 自動選択によるカード学習（リダイレクト）
- `/cards/{card_id}` - 特定カードの学習画面

#### カード編集・作成画面
- `/cards/new` - 新規カード作成
- `/cards/new?duplicate={card_id}` - 既存カードを複製
- `/cards/new?swapped={card_id}` - 表裏入替で新規作成
- `/cards/{card_id}/edit` - 既存カード編集

#### 検索結果画面
- `/search?q={keyword}` - キーワード検索
- `/search?tag={tagname}` - タグフィルター
- `/search?q={keyword}&tag={tag}&page={number}` - 複合検索

## Kubernetes構成

### Pods
1. **Frontend Pod**
   - **イメージ**: nginx:alpine + React build
   - **ポート**: 80
   - **リソース**: CPU 100m, Memory 128Mi

2. **Backend Pod**
   - **イメージ**: node:18-alpine + Express API
   - **ポート**: 3000
   - **リソース**: CPU 200m, Memory 256Mi

3. **Database Pod**
   - **イメージ**: postgres:15-alpine
   - **ポート**: 5432
   - **ストレージ**: PVC 10GB
   - **リソース**: CPU 200m, Memory 512Mi

### Services
1. **Frontend Service**
   - **タイプ**: NodePort
   - **ポート**: 30080 (外部) → 80 (内部)

2. **Backend Service**
   - **タイプ**: ClusterIP
   - **ポート**: 3000

3. **Database Service**
   - **タイプ**: ClusterIP
   - **ポート**: 5432

### ConfigMaps & Secrets
- **Database Config**: 接続情報
- **S3 Config**: バケット名、リージョン
- **App Config**: ランダムベースパス設定

### CronJobs
- **S3 Backup**: 日次JSONバックアップ (02:00 JST)
- **Image Cleanup**: 未使用画像削除 (週次)

## セキュリティ設計

### アクセス制御
- **IP制限**: 管理者IPからのSSHアクセスのみ
- **ランダム化**: 予測困難なURL構造
- **エラー隠蔽**: 404でアプリケーション存在を隠蔽

### データ保護
- **暗号化**: S3バケット暗号化有効
- **バックアップ**: 日次自動S3バックアップ
- **ログ**: CloudWatch Logsでアクセスログ記録

## コスト見積もり

### 月額コスト (ap-northeast-1)
- **EC2 t3.small**: ~$17
- **EBS 20GB**: ~$2
- **Elastic IP**: ~$3.6
- **CloudFront**: ~$1-3
- **S3**: ~$1-2
- **合計**: ~$24-28/月

## 必要なAWSリソース

### EC2関連
1. **EC2インスタンス**
   - インスタンスタイプ: t3.small
   - AMI: Ubuntu 24.04 LTS
   - キーペア: SSH接続用（新規作成または既存使用）
   - ストレージ: 20GB gp3 EBS

2. **セキュリティグループ**
   - 名前: flashcards-security-group
   - インバウンドルール:
     - SSH (22): 管理者IPのみ
     - HTTP (80): CloudFrontオリジンのみ
     - HTTPS (443): CloudFrontオリジンのみ
     - NodePort (30080): CloudFrontオリジンのみ

3. **Elastic IP**
   - 用途: EC2インスタンスへの固定IP割り当て
   - 関連付け: 作成したEC2インスタンス

### CloudFront関連
4. **CloudFront Distribution**
   - オリジン: Elastic IP + NodePort (例: 52.199.123.45:30080)
   - キャッシュ動作: 静的ファイル長期キャッシュ、API無効化
   - セキュリティ: HTTPS強制、カスタム404ページ

### S3関連
5. **S3バケット**
   - バケット名: `flashcards-app-[random-string]`
   - リージョン: ap-northeast-1
   - 用途: 画像保存、JSONバックアップ
   - アクセス制御: プライベート

6. **IAMロール（EC2用）**
   - 名前: flashcards-ec2-role
   - ポリシー: S3バケットへの読み書き権限
   - アタッチ先: EC2インスタンス

### ネットワーク関連
7. **VPC（デフォルト使用可）**
   - 既存VPC: デフォルトVPC使用推奨
   - サブネット: デフォルトパブリックサブネット

8. **インターネットゲートウェイ**
   - 用途: EC2のアウトバウンド通信
   - 関連付け: デフォルトVPC（通常は既存）

### 作成順序
1. キーペア → EC2接続用
2. セキュリティグループ → EC2保護用
3. EC2インスタンス → アプリケーション基盤
4. Elastic IP → 固定IP割り当て
5. S3バケット → データ保存用
6. IAMロール → S3アクセス権限
7. CloudFront Distribution → CDN設定

## 運用・バックアップ

### バックアップ戦略
- **データベース**: 日次S3バックアップ
- **アプリケーション**: Gitリポジトリ管理
- **設定**: minikubeマニフェストのバージョン管理

## デプロイメント手順

1. **EC2セットアップ**
   - インスタンス起動、Elastic IP割り当て
   - Docker、minikube、kubectlインストール

2. **minikube構成**
   - クラスタ起動、リソース作成
   - Pod、Service、PVCデプロイ

3. **CloudFront設定**
   - Distribution作成、オリジン設定
   - キャッシュ動作、セキュリティ設定

4. **S3設定**
   - バケット作成、IAMロール設定
   - バックアップスクリプト配置

5. **動作確認**
   - アプリケーション疎通確認
   - S3連携、バックアップ動作確認