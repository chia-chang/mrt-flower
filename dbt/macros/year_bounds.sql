-- Date bounds of the year, shared by every model and test so no file hard-codes dates.
-- year_start() = Jan 1 of the year, year_end() = Dec 31 of the year,
-- next_year_start() = Jan 1 of the next year. The year comes from vars.year
-- in dbt_project.yml, or from --vars 'year: 2026' at run time.
{% macro year_start() -%}
    date '{{ var("year") }}-01-01'
{%- endmacro %}

{% macro year_end() -%}
    date '{{ var("year") }}-12-31'
{%- endmacro %}

{% macro next_year_start() -%}
    date '{{ var("year") + 1 }}-01-01'
{%- endmacro %}
