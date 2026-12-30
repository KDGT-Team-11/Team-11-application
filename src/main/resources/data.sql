-- Team-11 | PostgreSQL data.sql
-- 専用ローカル開発DBの動作確認専用。本番で実行しない。
-- 11000番台の固定IDを予約し、再実行しても既存行を上書きしない。
-- 以前のテーブルに同じID/メール/自然キーがあるDBには投入しない。
-- デモの日時は初回実行時の日本時間を基点とする。再実行時に時刻はリセットしない。
-- ログイン用パスワードは手順書を参照。SQLにはBCryptハッシュのみを保存。
-- 割引率・キャンセル料の減額率・手数料率はサンプルであり、仕様の正式決定ではない。
SET search_path TO public;

-- 01 ユーザー（全デモアカウントのパスワードは開発用の共通パスワード）
-- 管理者のcreated_atから初回投入時刻を復元し、後続のデータ日時を揃える。
WITH seed_clock AS (
    SELECT date_trunc('minute', CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Tokyo') AS t
)
INSERT INTO users (user_id, name, email, password_hash, role, status, created_at, updated_at)
SELECT v.user_id, v.name, v.email, v.password_hash, v.role, v.status,
       c.t - INTERVAL '60 days', c.t
FROM (VALUES
    (11001, 'デモ管理者', 'admin@team11.example', '$2b$10$X1Vh6N3/E5QW3ZuuW5/yauXp3/wdVxdh5SrveF2UN4RMvaEgj46Dm', 'ADMIN', 'ACTIVE'),
    (11002, '元予約者（デモ）', 'customer@team11.example', '$2b$10$r1nPT/N6.k3a38t.yntKZuv3n/3vxjjn8pB/RW0hI6TdSs2qVSo.y', 'CUSTOMER', 'ACTIVE'),
    (11003, '再購入者（デモ）', 'buyer@team11.example', '$2b$10$q/LyMj0pcLQzAjUIOCgVgO.JAX92LhYPRwgXUgnKN8GmnLeu3d4hG', 'CUSTOMER', 'ACTIVE'),
    (11004, '一般利用者（デモ）', 'customer2@team11.example', '$2b$10$nSoioEwp/JhrgiT06ChN0e1xQXDih1EHF687IPitddxjspbScVyJG', 'CUSTOMER', 'ACTIVE'),
    (11005, '飲食店事業者（デモ）', 'restaurant@team11.example', '$2b$10$jW8uzBtvtmpGJp27lyCRwu3mBhcFodeGBJhOMimXUJXzIpWnV7o7e', 'BUSINESS', 'ACTIVE'),
    (11006, '美容院事業者（デモ）', 'salon@team11.example', '$2b$10$70oqeyTj3DOKqNVaSIpLJuD/8iD0xElviSKCw/xgYejuIPZfk9Ofe', 'BUSINESS', 'ACTIVE'),
    (11007, 'レンタル事業者（デモ）', 'rental@team11.example', '$2b$10$DfXNE2VN.hpD.Z4FoVxf..9/1AGvICPaBteZUIFSD3aXr.YGUSA1C', 'BUSINESS', 'ACTIVE'),
    (11008, '承認待ち事業者（デモ）', 'pending@team11.example', '$2b$10$WZNaKFY3rL2gBygu8kDSQOMus8gZET0weGcYbQEYFVX0QvCY2bh6y', 'BUSINESS', 'ACTIVE'),
    (11009, '却下事業者（デモ）', 'rejected@team11.example', '$2b$10$nBOOkptY2rfXSVpfiuIdjuvt04bhSj7l2SSC9UeWB0hFtho8msc8y', 'BUSINESS', 'ACTIVE'),
    (11010, '利用停止顧客（デモ）', 'suspended@team11.example', '$2b$10$xE1Q81uNwW2sJuOwOWnmLeGnI8LqCVgLMfrPVUktUmETRLejYP3da', 'CUSTOMER', 'SUSPENDED')
) AS v(user_id, name, email, password_hash, role, status)
CROSS JOIN seed_clock c
ON CONFLICT (user_id) DO NOTHING;

-- 02 事業者（承認済み3件、待ち1件、却下1件）
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
)
INSERT INTO businesses
    (business_id, user_id, business_name, address, phone_number, approval_status,
     reviewed_by, reviewed_at, rejection_reason, created_at, updated_at)
SELECT v.id, v.uid, v.name, v.address, '000-0000-0000', v.status,
       v.reviewer,
       CASE WHEN v.reviewer IS NOT NULL THEN c.t - INTERVAL '20 days' END,
       v.reason, c.t - INTERVAL '59 days', c.t
FROM (VALUES
    (11001, 11005, 'Team11 デモ飲食', '神奈川県横浜市中区 テスト所在地', 'APPROVED', 11001, NULL),
    (11002, 11006, 'Team11 デモ美容', '神奈川県横浜市西区 テスト所在地', 'APPROVED', 11001, NULL),
    (11003, 11007, 'Team11 デモスペース', '神奈川県横浜市中区 テスト所在地', 'APPROVED', 11001, NULL),
    (11004, 11008, 'Team11 承認待ち（デモ）', '東京都新宿区 テスト所在地', 'PENDING', NULL, NULL),
    (11005, 11009, 'Team11 却下（デモ）', '東京都渋谷区 テスト所在地', 'REJECTED', 11001, 'デモ：申請内容の確認が必要')
) AS v(id, uid, name, address, status, reviewer, reason)
CROSS JOIN seed_clock c
ON CONFLICT (business_id) DO NOTHING;

-- 03 規約同意履歴（2種類×5事業者）
INSERT INTO business_agreements (agreement_id, business_id, agreement_type, version, agreed_at)
SELECT 11000 + (b.business_id - 11000) * 10 + a.n,
       b.business_id, a.kind, 'demo-v1', b.created_at
FROM businesses b
CROSS JOIN (VALUES (1, 'TERMS_OF_SERVICE'), (2, 'RESALE_TERMS')) AS a(n, kind)
WHERE b.business_id BETWEEN 11001 AND 11005
ON CONFLICT (agreement_id) DO NOTHING;

-- 04 カテゴリ
INSERT INTO categories (category_id, name) VALUES
    (11001, '飲食店'),
    (11002, '美容院'),
    (11003, 'レンタルスペース')
ON CONFLICT (category_id) DO NOTHING;

-- 05 店舗（公開3件、承認待ち1件、管理者停止1件、却下1件）
INSERT INTO stores
    (store_id, business_id, category_id, name, description, postal_code, prefecture,
     city, address, phone_number, is_published, is_suspended, created_at, updated_at)
SELECT v.id, v.bid, v.cid, v.name, v.description, '000-0000', v.pref, v.city,
       'テスト所在地（実在の店舗ではありません）', '000-0000-0000', v.published, v.suspended,
       b.created_at, b.updated_at
FROM (VALUES
    (11001, 11001, 11001, 'デモレストラン', 'ランチ・ディナーの動作確認用店舗', '神奈川県', '横浜市中区', TRUE, FALSE),
    (11002, 11002, 11002, 'デモヘアサロン', '美容サービスの動作確認用店舗', '神奈川県', '横浜市西区', TRUE, FALSE),
    (11003, 11003, 11003, 'デモレンタルスペース', 'キャンセル枠の再販売確認用店舗', '神奈川県', '横浜市中区', TRUE, FALSE),
    (11004, 11004, 11001, '承認待ちデモ店舗', '公開対象外', '東京都', '新宿区', FALSE, FALSE),
    (11005, 11001, 11001, '管理者停止デモ店舗', '公開設定は有効でも管理者停止中', '神奈川県', '横浜市中区', TRUE, TRUE),
    (11006, 11005, 11001, '却下デモ店舗', '公開対象外', '東京都', '渋谷区', FALSE, FALSE)
) AS v(id, bid, cid, name, description, pref, city, published, suspended)
JOIN businesses b ON b.business_id = v.bid
ON CONFLICT (store_id) DO NOTHING;

-- 06 営業時間（各店舗の7曜日。承認待ち店舗は日曜定休）
INSERT INTO business_hours
    (business_hour_id, store_id, day_of_week, opening_time, closing_time, is_closed)
SELECT 11000 + (s.store_id - 11000) * 10 + d.dow,
       s.store_id, d.dow,
       CASE WHEN s.store_id = 11004 AND d.dow = 7 THEN NULL
            WHEN s.store_id = 11003 THEN TIME '00:00:00'
            ELSE TIME '09:00:00' END,
       CASE WHEN s.store_id = 11004 AND d.dow = 7 THEN NULL
            WHEN s.store_id = 11003 THEN TIME '23:59:59'
            ELSE TIME '21:00:00' END,
       (s.store_id = 11004 AND d.dow = 7)
FROM stores s CROSS JOIN generate_series(1,7) AS d(dow)
WHERE s.store_id BETWEEN 11001 AND 11006
ON CONFLICT (business_hour_id) DO NOTHING;

-- 07 サービス
INSERT INTO services
    (service_id, store_id, name, description, regular_price, duration_minutes,
     is_published, created_at, updated_at)
SELECT v.id, v.sid, v.name, v.description, v.price, 60, v.published, s.created_at, s.updated_at
FROM (VALUES
    (11001, 11001, 'お食事コース', '60分コース', 10000, TRUE),
    (11002, 11002, 'カット・トリートメント', '60分コース', 8000, TRUE),
    (11003, 11003, 'レンタルスペース60分', '1枠60分', 10000, TRUE),
    (11004, 11004, '承認待ちサービス', '公開対象外', 5000, FALSE),
    (11005, 11005, '停止店舗サービス', '公開対象外', 10000, TRUE),
    (11006, 11006, '却下店舗サービス', '公開対象外', 6000, FALSE)
) AS v(id, sid, name, description, price, published)
JOIN stores s ON s.store_id = v.sid
ON CONFLICT (service_id) DO NOTHING;

-- 08 キャンセル規定（各店舗で設定可能。以下は例のみ）
-- threshold_days以上ではなく、日数以上となる最小の閾値を選択する。
-- 0日:100%、1日:50%、2〜3日:20%、4日以上:0%（美容院のみ80/40/10）。
INSERT INTO cancellation_policies
    (cancellation_policy_id, store_id, threshold_days, cancellation_fee_rate, created_at, updated_at)
SELECT 11000 + (s.store_id - 11000) * 10 + r.n, s.store_id, r.days,
       CASE WHEN s.store_id = 11002 THEN r.salon_rate ELSE r.default_rate END,
       s.created_at, s.updated_at
FROM stores s
CROSS JOIN (VALUES (1,0,100,80), (2,1,50,40), (3,3,20,10)) AS r(n, days, default_rate, salon_rate)
WHERE s.store_id BETWEEN 11001 AND 11006
ON CONFLICT (cancellation_policy_id) DO NOTHING;

-- 09 自動再販売設定（48時間前以内、割引開始24時間前、販売終了30分前）
-- 最大割引率・最低価格は店舗別のサンプル。
INSERT INTO discount_rules
    (discount_rule_id, store_id, resale_enabled, resale_target_minutes, max_discount_rate,
     minimum_price, discount_start_minutes, sales_deadline_minutes, created_at, updated_at)
SELECT v.id, v.sid, v.enabled, 2880, v.max_rate, v.min_price, 1440, 30, s.created_at, s.updated_at
FROM (VALUES
    (11001,11001,TRUE,50,5000),
    (11002,11002,TRUE,40,5000),
    (11003,11003,TRUE,60,4000),
    (11004,11004,FALSE,40,3000),
    (11005,11005,FALSE,50,5000),
    (11006,11006,FALSE,40,3500)
) AS v(id,sid,enabled,max_rate,min_price)
JOIN stores s ON s.store_id = v.sid
ON CONFLICT (discount_rule_id) DO NOTHING;

-- 10 予約枠（初回投入時の日本時間から相対的に設定）
-- 11003は今から約3時間後のキャンセル枠（初期販売終了は利用開始30分前）。
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
), slots AS (
    SELECT v.id, v.sid, v.start_at, v.status, c.t
    FROM seed_clock c
    CROSS JOIN LATERAL (VALUES
        (11001, 11001, date_trunc('day', c.t) + INTERVAL '1 day 12 hours', 'AVAILABLE'),
        (11002, 11002, date_trunc('day', c.t) + INTERVAL '1 day 14 hours', 'RESERVED'),
        (11003, 11003,
         CASE WHEN CAST(c.t + INTERVAL '3 hours' AS TIME) >= TIME '23:00:00'
              THEN date_trunc('day', c.t + INTERVAL '3 hours') + INTERVAL '1 day'
              ELSE c.t + INTERVAL '3 hours' END, 'RESALE'),
        (11004, 11003, date_trunc('day', c.t) - INTERVAL '1 day' + INTERVAL '12 hours', 'CLOSED'),
        (11005, 11003, date_trunc('day', c.t) - INTERVAL '1 day' + INTERVAL '16 hours', 'CLOSED'),
        (11006, 11003,
         CASE WHEN CAST(c.t + INTERVAL '6 hours' AS TIME) >= TIME '23:00:00'
              THEN date_trunc('day', c.t + INTERVAL '6 hours') + INTERVAL '1 day'
              ELSE c.t + INTERVAL '6 hours' END, 'CLOSED'),
        (11007, 11002, date_trunc('day', c.t) + INTERVAL '2 days 15 hours', 'AVAILABLE'),
        (11008, 11004,
         CASE WHEN EXTRACT(ISODOW FROM c.t + INTERVAL '1 day') = 7
              THEN date_trunc('day', c.t) + INTERVAL '2 days 12 hours'
              ELSE date_trunc('day', c.t) + INTERVAL '1 day 12 hours' END, 'AVAILABLE'),
        (11009, 11005, date_trunc('day', c.t) + INTERVAL '1 day 12 hours', 'AVAILABLE'),
        (11010, 11001, date_trunc('day', c.t) - INTERVAL '1 day' + INTERVAL '18 hours', 'CLOSED'),
        (11011, 11006, date_trunc('day', c.t) + INTERVAL '1 day 12 hours', 'AVAILABLE')
    ) AS v(id, sid, start_at, status)
)
INSERT INTO reservation_slots
    (reservation_slot_id, service_id, start_at, end_at, regular_price, status, created_at, updated_at)
SELECT sl.id, sl.sid, sl.start_at, sl.start_at + INTERVAL '1 hour', s.regular_price,
       sl.status, sl.t - INTERVAL '15 days', sl.t
FROM slots sl JOIN services s ON s.service_id = sl.sid
ON CONFLICT (reservation_slot_id) DO NOTHING;

-- 11 通常予約の履歴（再販売元の予約を含む）
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
)
INSERT INTO reservations
    (reservation_id, user_id, reservation_slot_id, cancellation_slot_id,
     regular_price, reservation_price, status, reserved_at, updated_at)
SELECT v.id, v.uid, sl.reservation_slot_id, NULL, sl.regular_price, sl.regular_price, v.status,
       CASE WHEN v.status IN ('CONFIRMED','FAILED') THEN c.t - INTERVAL '30 minutes'
            ELSE sl.start_at - INTERVAL '2 days' END, c.t
FROM (VALUES
    (11001, 11004, 11002, 'CONFIRMED'),
    (11002, 11002, 11003, 'CANCELLED'),
    (11003, 11002, 11004, 'CANCELLED'),
    (11004, 11002, 11005, 'CANCELLED'),
    (11005, 11002, 11006, 'CANCELLED'),
    (11006, 11004, 11007, 'FAILED'),
    (11009, 11004, 11010, 'COMPLETED')
) AS v(id, uid, slot_id, status)
JOIN reservation_slots sl ON sl.reservation_slot_id = v.slot_id
CROSS JOIN seed_clock c
ON CONFLICT (reservation_id) DO NOTHING;

-- 12 予約時点のキャンセル規定（元予約）
INSERT INTO reservation_cancellation_policies
    (reservation_cancellation_policy_id, reservation_id, threshold_days, cancellation_fee_rate)
SELECT 11000 + (r.reservation_id - 11000) * 10 + CASE cp.threshold_days WHEN 0 THEN 1 WHEN 1 THEN 2 ELSE 3 END,
       r.reservation_id, cp.threshold_days, cp.cancellation_fee_rate
FROM reservations r
JOIN reservation_slots sl ON sl.reservation_slot_id = r.reservation_slot_id
JOIN services se ON se.service_id = sl.service_id
JOIN cancellation_policies cp ON cp.store_id = se.store_id
WHERE r.reservation_id IN (11001,11002,11003,11004,11005,11006,11009)
  AND cp.threshold_days IN (0,1,3)
ON CONFLICT (reservation_cancellation_policy_id) DO NOTHING;

-- 13 キャンセル履歴（日付差に基づいて保存された規定を適用）
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
), candidates AS (
    SELECT v.id, r.reservation_id, r.reservation_price, sl.start_at,
           CASE v.id
                WHEN 11001 THEN c.t - INTERVAL '20 minutes'
                WHEN 11004 THEN c.t - INTERVAL '20 minutes'
                ELSE sl.start_at - INTERVAL '2 hours'
           END AS cancelled_at
    FROM (VALUES (11001,11002),(11002,11003),(11003,11004),(11004,11005)) AS v(id,rid)
    JOIN reservations r ON r.reservation_id = v.rid
    JOIN reservation_slots sl ON sl.reservation_slot_id = r.reservation_slot_id
    CROSS JOIN seed_clock c
), rated AS (
    SELECT x.*, COALESCE(
        (SELECT cp.cancellation_fee_rate
         FROM reservation_cancellation_policies cp
         WHERE cp.reservation_id = x.reservation_id
           AND cp.threshold_days >= (CAST(x.start_at AS DATE) - CAST(x.cancelled_at AS DATE))
         ORDER BY cp.threshold_days LIMIT 1), 0
    ) AS applied_rate
    FROM candidates x
)
INSERT INTO cancellations (cancellation_id, reservation_id, cancellation_fee_rate, base_cancellation_fee, cancelled_at)
SELECT id, reservation_id, applied_rate, ROUND(reservation_price * applied_rate / 100, 2), cancelled_at
FROM rated
ON CONFLICT (cancellation_id) DO NOTHING;

-- 14 キャンセル枠（販売中、販売済み、期限切れ、手動停止）
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
)
INSERT INTO cancellation_slots
    (cancellation_slot_id, cancellation_id, current_price, minimum_price, max_discount_rate,
     discount_start_at, sales_deadline, status, published_at, sold_at, stopped_at, created_at, updated_at)
SELECT v.id, ca.cancellation_id, v.price, dr.minimum_price, dr.max_discount_rate,
       sl.start_at - dr.discount_start_minutes * INTERVAL '1 minute',
       sl.start_at - dr.sales_deadline_minutes * INTERVAL '1 minute',
       v.status, ca.cancelled_at,
       CASE WHEN v.status = 'SOLD' THEN ca.cancelled_at + INTERVAL '30 minutes' END,
       CASE WHEN v.status = 'STOPPED' THEN c.t - INTERVAL '5 minutes' END,
       ca.cancelled_at, c.t
FROM (VALUES
    (11001, 11001, 7000, 'ON_SALE'),
    (11002, 11002, 6000, 'SOLD'),
    (11003, 11003, 4000, 'EXPIRED'),
    (11004, 11004, 8000, 'STOPPED')
) AS v(id, cid, price, status)
JOIN cancellations ca ON ca.cancellation_id = v.cid
JOIN reservations r ON r.reservation_id = ca.reservation_id
JOIN reservation_slots sl ON sl.reservation_slot_id = r.reservation_slot_id
JOIN services s ON s.service_id = sl.service_id
JOIN discount_rules dr ON dr.store_id = s.store_id
CROSS JOIN seed_clock c
ON CONFLICT (cancellation_slot_id) DO NOTHING;

-- 15 再販売購入履歴（成功1件、決済失敗1件）
-- 元予約と同じ予約枠に紐付け、キャンセル枠FKを設定する。
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
)
INSERT INTO reservations
    (reservation_id, user_id, reservation_slot_id, cancellation_slot_id,
     regular_price, reservation_price, status, reserved_at, updated_at)
SELECT v.id, v.uid, orig.reservation_slot_id, cs.cancellation_slot_id,
       orig.regular_price, cs.current_price, v.status,
       CASE WHEN v.status = 'COMPLETED' THEN cs.sold_at ELSE c.t - INTERVAL '5 minutes' END, c.t
FROM (VALUES
    (11007,11003,11002,'COMPLETED'),
    (11008,11003,11001,'FAILED')
) AS v(id,uid,csid,status)
JOIN cancellation_slots cs ON cs.cancellation_slot_id = v.csid
JOIN cancellations ca ON ca.cancellation_id = cs.cancellation_id
JOIN reservations orig ON orig.reservation_id = ca.reservation_id
CROSS JOIN seed_clock c
ON CONFLICT (reservation_id) DO NOTHING;

-- 再販売購入時点のキャンセル規定も保存（失敗履歴を含む）
INSERT INTO reservation_cancellation_policies
    (reservation_cancellation_policy_id, reservation_id, threshold_days, cancellation_fee_rate)
SELECT 11000 + (r.reservation_id - 11000) * 10 + CASE cp.threshold_days WHEN 0 THEN 1 WHEN 1 THEN 2 ELSE 3 END,
       r.reservation_id, cp.threshold_days, cp.cancellation_fee_rate
FROM reservations r
JOIN reservation_slots sl ON sl.reservation_slot_id = r.reservation_slot_id
JOIN services se ON se.service_id = sl.service_id
JOIN cancellation_policies cp ON cp.store_id = se.store_id
WHERE r.reservation_id IN (11007,11008) AND cp.threshold_days IN (0,1,3)
ON CONFLICT (reservation_cancellation_policy_id) DO NOTHING;

-- 16 価格変更履歴（テスト用の結果値。F-25の具体的な割引計算式は未確定）
INSERT INTO price_histories
    (price_history_id, cancellation_slot_id, previous_price, new_price, reason, changed_at)
SELECT v.id, cs.cancellation_slot_id, v.old_price, v.new_price, v.reason,
       CASE WHEN v.id = 11005 THEN cs.sold_at ELSE cs.published_at END
FROM (VALUES
    (11001,11001,10000,7000,'自動割引（デモ）'),
    (11002,11002,10000,7000,'初回割引（デモ）'),
    (11003,11003,10000,4000,'最低販売価格適用（デモ）'),
    (11004,11004,10000,8000,'自動割引（デモ）'),
    (11005,11002,7000,6000,'価格更新（デモ）')
) AS v(id, csid, old_price, new_price, reason)
JOIN cancellation_slots cs ON cs.cancellation_slot_id = v.csid
ON CONFLICT (price_history_id) DO NOTHING;

-- 17 モック決済履歴（FAILEDも予約履歴とセットで保持）
INSERT INTO payments
    (payment_id, reservation_id, amount, status, idempotency_key, failure_reason, paid_at, created_at)
SELECT r.reservation_id, r.reservation_id, r.reservation_price,
       CASE WHEN r.status = 'FAILED' THEN 'FAILED' ELSE 'SUCCESS' END,
       'demo-payment-' || CAST(r.reservation_id AS VARCHAR),
       CASE WHEN r.status = 'FAILED' THEN 'デモ用モック決済失敗' END,
       CASE WHEN r.status <> 'FAILED' THEN r.reserved_at END,
       r.reserved_at
FROM reservations r
WHERE r.reservation_id BETWEEN 11001 AND 11009
ON CONFLICT (payment_id) DO NOTHING;

-- 18 精算
-- デモの仮定：再販売成立時は基本キャンセル料の20%を徴収、手数料は再販売額の10%。
-- これらの数値は確定した本番仕様ではない。
WITH source_data AS (
    SELECT cs.*, ca.base_cancellation_fee, r.reservation_price,
           CASE WHEN cs.status = 'SOLD' THEN cs.current_price ELSE 0 END AS resale_price,
           CASE WHEN cs.status = 'SOLD' THEN ROUND(ca.base_cancellation_fee * 0.20, 2)
                ELSE ca.base_cancellation_fee END AS final_fee
    FROM cancellation_slots cs
    JOIN cancellations ca ON ca.cancellation_id = cs.cancellation_id
    JOIN reservations r ON r.reservation_id = ca.reservation_id
    WHERE cs.cancellation_slot_id BETWEEN 11001 AND 11004
)
INSERT INTO settlements
    (settlement_id, cancellation_id, resale_amount, cancellation_fee, refund_amount,
     commission_rate, commission_amount, store_revenue, status, settled_at, created_at, updated_at)
SELECT cancellation_slot_id, cancellation_id,
       CASE WHEN status <> 'ON_SALE' THEN resale_price END,
       CASE WHEN status <> 'ON_SALE' THEN final_fee END,
       CASE WHEN status <> 'ON_SALE' THEN reservation_price - final_fee END,
       CASE WHEN status <> 'ON_SALE' THEN 10 END,
       CASE WHEN status <> 'ON_SALE' THEN ROUND(resale_price * 0.10, 2) END,
       CASE WHEN status <> 'ON_SALE' THEN resale_price + final_fee - ROUND(resale_price * 0.10, 2) END,
       CASE WHEN status = 'ON_SALE' THEN 'PENDING' ELSE 'CONFIRMED' END,
       CASE WHEN status = 'SOLD' THEN sold_at
            WHEN status = 'EXPIRED' THEN sales_deadline
            WHEN status = 'STOPPED' THEN stopped_at END,
       created_at, updated_at
FROM source_data
ON CONFLICT (settlement_id) DO NOTHING;

-- 19 希望条件
WITH seed_clock AS (
    SELECT created_at + INTERVAL '60 days' AS t FROM users WHERE user_id = 11001
)
INSERT INTO user_preferences
    (preference_id, user_id, prefecture, city, preferred_start_at, preferred_end_at,
     min_price, max_price, created_at, updated_at)
SELECT v.id, v.uid, '神奈川県', v.city, c.t, c.t + INTERVAL '2 days', v.min_price, v.max_price, c.t, c.t
FROM (VALUES
    (11001, 11003, '横浜市中区', 0, 8000),
    (11002, 11004, NULL, 0, 10000)
) AS v(id,uid,city,min_price,max_price)
CROSS JOIN seed_clock c
ON CONFLICT (preference_id) DO NOTHING;

INSERT INTO user_preference_categories (preference_id, category_id) VALUES
    (11001,11003),
    (11002,11001),
    (11002,11002)
ON CONFLICT (preference_id, category_id) DO NOTHING;

-- 固定ID投入後、18本のIDENTITYシーケンスを現在の最大ID以上へ進める。
-- 既存シーケンス値より小さくしない。アプリを停止した状態で初期化する。
WITH seqs(seq_name, max_id) AS (
    VALUES
        (pg_get_serial_sequence('public.users', 'user_id'), (SELECT MAX(user_id) FROM users)),
        (pg_get_serial_sequence('public.businesses', 'business_id'), (SELECT MAX(business_id) FROM businesses)),
        (pg_get_serial_sequence('public.business_agreements', 'agreement_id'), (SELECT MAX(agreement_id) FROM business_agreements)),
        (pg_get_serial_sequence('public.categories', 'category_id'), (SELECT MAX(category_id) FROM categories)),
        (pg_get_serial_sequence('public.stores', 'store_id'), (SELECT MAX(store_id) FROM stores)),
        (pg_get_serial_sequence('public.business_hours', 'business_hour_id'), (SELECT MAX(business_hour_id) FROM business_hours)),
        (pg_get_serial_sequence('public.services', 'service_id'), (SELECT MAX(service_id) FROM services)),
        (pg_get_serial_sequence('public.reservation_slots', 'reservation_slot_id'), (SELECT MAX(reservation_slot_id) FROM reservation_slots)),
        (pg_get_serial_sequence('public.reservations', 'reservation_id'), (SELECT MAX(reservation_id) FROM reservations)),
        (pg_get_serial_sequence('public.cancellation_policies', 'cancellation_policy_id'), (SELECT MAX(cancellation_policy_id) FROM cancellation_policies)),
        (pg_get_serial_sequence('public.reservation_cancellation_policies', 'reservation_cancellation_policy_id'), (SELECT MAX(reservation_cancellation_policy_id) FROM reservation_cancellation_policies)),
        (pg_get_serial_sequence('public.cancellations', 'cancellation_id'), (SELECT MAX(cancellation_id) FROM cancellations)),
        (pg_get_serial_sequence('public.discount_rules', 'discount_rule_id'), (SELECT MAX(discount_rule_id) FROM discount_rules)),
        (pg_get_serial_sequence('public.cancellation_slots', 'cancellation_slot_id'), (SELECT MAX(cancellation_slot_id) FROM cancellation_slots)),
        (pg_get_serial_sequence('public.price_histories', 'price_history_id'), (SELECT MAX(price_history_id) FROM price_histories)),
        (pg_get_serial_sequence('public.payments', 'payment_id'), (SELECT MAX(payment_id) FROM payments)),
        (pg_get_serial_sequence('public.settlements', 'settlement_id'), (SELECT MAX(settlement_id) FROM settlements)),
        (pg_get_serial_sequence('public.user_preferences', 'preference_id'), (SELECT MAX(preference_id) FROM user_preferences))
)
SELECT setval(seqs.seq_name::regclass, GREATEST(seqs.max_id, COALESCE(ps.last_value, 1)), TRUE)
FROM seqs
JOIN pg_sequences ps
  ON to_regclass(format('%I.%I', ps.schemaname, ps.sequencename)) = seqs.seq_name::regclass
WHERE seqs.seq_name IS NOT NULL AND seqs.max_id IS NOT NULL;
