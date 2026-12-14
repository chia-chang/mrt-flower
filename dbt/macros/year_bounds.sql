-- 年份的日期範圍，所有模型和測試共用，避免每個檔案各寫一次日期。
-- year_start() = 那年 1 月 1 日，year_end() = 那年 12 月 31 日，
-- next_year_start() = 隔年 1 月 1 日。年份來自 dbt_project.yml 的 vars.year，
-- 或執行時的 --vars 'year: 2026'。
{% macro year_start() -%}
    date '{{ var("year") }}-01-01'
{%- endmacro %}

{% macro year_end() -%}
    date '{{ var("year") }}-12-31'
{%- endmacro %}

{% macro next_year_start() -%}
    date '{{ var("year") + 1 }}-01-01'
{%- endmacro %}
