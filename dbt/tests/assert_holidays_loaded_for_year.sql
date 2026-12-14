-- 做新的一年之前，要先把那年的國定假日加進 seeds/holidays.csv。
-- 如果忘了加，dbt 不會報錯，只會把所有假日都當成平常日，花的顏色就錯了。
-- 每一年至少有元旦，所以那一年一列都沒有，就代表還沒加。
select {{ var('year') }} as year
where not exists (
    select 1 from {{ ref('stg_reference__holidays') }}
)
