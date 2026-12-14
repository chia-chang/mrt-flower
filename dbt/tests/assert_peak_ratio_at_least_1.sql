-- 花心星星 peak_ratio = 最忙一小時 / 06-23 點的平均每小時人次。
-- 最大值不可能小於平均值，所以 peak_ratio 一定 >= 1。
-- 小於 1 代表公式或時段範圍寫錯了。2025 實際範圍約 1.53 到 2.42。
select date, peak_ratio
from {{ ref('fct_daily_ridership') }}
where peak_ratio < 1
