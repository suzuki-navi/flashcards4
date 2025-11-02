-- Sample SQL Queries for Flashcards Application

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
    INSERT INTO flashcards (front_text, back_text, front_image_s3_key, back_image_s3_key)
    VALUES ($1, $2, $3, $4)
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

-- タグでフィルタリング
SELECT DISTINCT f.* FROM flashcards f
JOIN flashcard_tags ft ON f.id = ft.flashcard_id
JOIN tags t ON ft.tag_id = t.id
WHERE t.name = ANY($1)  -- $1 = array of tag names
AND EXISTS (
    SELECT 1 FROM flashcard_tags ft2
    JOIN tags t2 ON ft2.tag_id = t2.id
    WHERE ft2.flashcard_id = f.id AND t2.name = 'active'
);

-- 学習履歴の記録
INSERT INTO study_history (flashcard_id, result, response_time_ms)
VALUES ($1, $2, $3);

-- カードの学習統計取得
SELECT
    f.id,
    f.front_text,
    f.back_text,
    COUNT(sh.id) as total_studies,
    COUNT(CASE WHEN sh.result = 'Good' THEN 1 END) as correct_count,
    COUNT(CASE WHEN sh.result = 'Again' THEN 1 END) as again_count,
    COUNT(CASE WHEN sh.result = 'Hard' THEN 1 END) as hard_count,
    MAX(sh.studied_at) as last_studied,
    AVG(sh.response_time_ms) as avg_response_time
FROM flashcards f
LEFT JOIN study_history sh ON f.id = sh.flashcard_id
JOIN flashcard_tags ft ON f.id = ft.flashcard_id
JOIN tags t ON ft.tag_id = t.id
WHERE t.name = 'active'
GROUP BY f.id, f.front_text, f.back_text;

-- 全タグ取得
SELECT * FROM tags ORDER BY name;

-- カードのタグ更新（既存タグを全て削除して新しいタグを設定）
-- Step 1: 既存タグを削除
DELETE FROM flashcard_tags WHERE flashcard_id = $1;

-- Step 2: 新しいタグを追加
INSERT INTO flashcard_tags (flashcard_id, tag_id)
SELECT $1, t.id FROM tags t WHERE t.name = ANY($2);  -- $2 = array of tag names