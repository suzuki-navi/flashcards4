# Kubernetes・minikube設計ドキュメント

## 概要

フラッシュカードアプリケーションのKubernetes環境設計。Kubernetesの学習を兼ねた単一EC2インスタンス上でのminikube構成。

## 基本方針

### 目的
- **Kubernetesの学習**: 実践的な学習環境を提供
- **個人利用**: 単一ユーザー向けの軽量構成
- **コスト効率**: 低コストでの運用

### 構成
- **単一ノード**: EC2インスタンス1台でのminikube実行
- **NodePort接続**: CloudFrontからminikubeへの直接アクセス

## インフラ要件

### EC2インスタンス仕様
- **インスタンスタイプ**: t3.small (1 vCPU, 2GB RAM)
- **OS**: Ubuntu 24.04 LTS
- **ストレージ**: 20GB gp3

### メモリ使用量配分
```
Ubuntu 24.04: ~400MB
minikube: ~200-300MB
PostgreSQL: ~150MB
Node.js API: ~100MB
Nginx: ~20MB
空き容量: ~1GB
```

## Kubernetesリソース構成

### Pods
1. **Frontend Pod**
   - **イメージ**: nginx:alpine + React build
   - **ポート**: 80
   - **リソース制限**: CPU 100m, Memory 128Mi

2. **Backend Pod**
   - **イメージ**: node:18-alpine + Express API
   - **ポート**: 3000
   - **リソース制限**: CPU 200m, Memory 256Mi

3. **Database Pod**
   - **イメージ**: postgres:15-alpine
   - **ポート**: 5432
   - **ストレージ**: PVC 10GB
   - **リソース制限**: CPU 200m, Memory 512Mi

### Services
1. **Frontend Service**
   - **タイプ**: NodePort
   - **ポート**: 30080 (外部) → 80 (内部)
   - **用途**: CloudFrontからのアクセス

2. **Backend Service**
   - **タイプ**: ClusterIP
   - **ポート**: 3000
   - **用途**: Frontend からのAPI通信

3. **Database Service**
   - **タイプ**: ClusterIP
   - **ポート**: 5432
   - **用途**: Backend からのDB接続

### 永続化ストレージ
- **PersistentVolume**: 10GB
- **PersistentVolumeClaim**: PostgreSQL用データ永続化
- **StorageClass**: 標準（minikube default）

### ConfigMaps & Secrets
- **Database Config**: 接続情報、環境変数
- **S3 Config**: バケット名、リージョン設定
- **App Config**: ランダムベースパス、API設定

### CronJobs
- **S3 Backup**: 日次JSONバックアップ (02:00 JST)
- **Image Cleanup**: 未使用画像削除 (週次)

## ネットワーク設計

### 外部アクセス
```
Internet → CloudFront → EC2:30080 → minikube NodePort → Frontend Pod
```

### 内部通信
```
Frontend Pod → Backend Service (ClusterIP) → Backend Pod
Backend Pod → Database Service (ClusterIP) → Database Pod
```

### ポート設定
- **NodePort**: 30080 (CloudFront接続用)
- **API通信**: 3000 (内部通信)
- **データベース**: 5432 (内部通信)

## セキュリティ設定

### Pod Security
- **非特権実行**: すべてのPodで非rootユーザー実行
- **リソース制限**: CPU/Memory制限の厳格な設定
- **ネットワークポリシー**: 必要最小限の通信のみ許可

### Secret管理
- **データベース認証情報**: Kubernetes Secrets
- **S3アクセスキー**: Kubernetes Secrets
- **環境変数**: ConfigMapで管理

## デプロイメント手順

### 1. EC2セットアップ
```bash
# Docker インストール
sudo apt update && sudo apt install -y docker.io
sudo usermod -aG docker $USER

# minikube インストール
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# kubectl インストール
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

### 2. minikube起動
```bash
# クラスタ起動
minikube start --driver=docker --memory=1800 --cpus=1

# NodePort サービス有効化
minikube addons enable ingress
```

### 3. アプリケーションデプロイ
```bash
# 名前空間作成
kubectl create namespace flashcards

# ConfigMap/Secret適用
kubectl apply -f k8s/configmap.yaml -n flashcards
kubectl apply -f k8s/secrets.yaml -n flashcards

# PVC作成
kubectl apply -f k8s/pvc.yaml -n flashcards

# アプリケーションデプロイ
kubectl apply -f k8s/database.yaml -n flashcards
kubectl apply -f k8s/backend.yaml -n flashcards
kubectl apply -f k8s/frontend.yaml -n flashcards

# CronJob設定
kubectl apply -f k8s/cronjobs.yaml -n flashcards
```

## 監視・管理

### ヘルスチェック
- **Liveness Probe**: アプリケーション生存確認
- **Readiness Probe**: トラフィック受信準備確認
- **Startup Probe**: 初期化完了確認

### ログ管理
- **stdout/stderr**: 標準的なKubernetesログ出力
- **ログローテーション**: 自動ログ管理
- **デバッグ**: `kubectl logs` でのログ確認

### リソース監視
```bash
# Pod状態確認
kubectl get pods -n flashcards

# リソース使用量確認
kubectl top pods -n flashcards

# サービス確認
kubectl get services -n flashcards
```

## バックアップ・復旧

### データバックアップ
- **PostgreSQL**: pg_dump経由での定期バックアップ
- **S3同期**: 日次でのJSONエクスポート
- **設定管理**: マニフェストファイルのGit管理

### 災害復旧
- **PVC復旧**: バックアップからのデータ復元
- **設定復旧**: Git履歴からのマニフェスト復元
- **アプリケーション復旧**: 自動化されたデプロイスクリプト

## 運用上の利点

- **学習効果**: 実践的なKubernetes体験
- **拡張性**: 将来的なマルチノード対応可能
- **管理効率**: 宣言的設定によるインフラ管理
- **ポータビリティ**: 他の環境への移行が容易