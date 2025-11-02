-- Flashcards Database Schema
-- Based on chat/01-design-specs.md requirements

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
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) UNIQUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 単語帳とタグの中間テーブル（多対多関係）
CREATE TABLE flashcard_tags (
    flashcard_id UUID NOT NULL REFERENCES flashcards(id) ON DELETE CASCADE,
    tag_id UUID NOT NULL REFERENCES tags(id) ON DELETE CASCADE,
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

-- "active"タグを事前に作成（削除状態管理用）
INSERT INTO tags (name) VALUES ('active');