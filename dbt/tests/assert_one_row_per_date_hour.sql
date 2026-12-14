-- int_hourly_ridership 的「粒度」是一天一小時一列。
-- 如果同一天同一小時出現兩列，代表彙整寫錯了，後面的花瓣會被重複加總。
select trip_date, hour, count(*) as n
from {{ ref('int_hourly_ridership') }}
group by trip_date, hour
having count(*) > 1
