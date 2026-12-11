-- 2025 年有 365 天，mart 一天一列，所以一定是 365 列。
-- 之前出過 366 列的錯（12 月檔多帶了 2026-01-01），這個測試防止它再發生。
-- dbt 的規則：查詢「回傳任何一列」就算失敗。
select count(*) as days
from {{ ref('mart_daily_2025') }}
having count(*) != 365
