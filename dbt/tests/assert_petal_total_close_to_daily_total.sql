-- 花瓣用「營運日」（06:00 到隔天 06:00），daily_total 用「日曆日」（00:00-23:59），
-- 所以兩者每天會差一點（凌晨那幾小時歸屬不同）。2025 實際差距在 -2% 到 +6.5% 之間。
-- 如果差到 10% 以上，代表資料缺了一段（例如某個月的檔案沒讀到），要回頭檢查。
select date, daily_total, petal_total,
       petal_total * 1.0 / daily_total - 1 as diff_pct
from {{ ref('fct_daily_ridership') }}
where abs(petal_total * 1.0 / daily_total - 1) > 0.10
