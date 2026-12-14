-- Before building a new year, its public holidays must be added to seeds/holidays.csv.
-- If they are missing, dbt would not error: every holiday would quietly be treated
-- as a normal day and the flower colours would be wrong.
-- Every year has at least New Year's Day, so zero rows for the year means not loaded yet.
select {{ var('year') }} as year
where not exists (
    select 1 from {{ ref('stg_reference__holidays') }}
)
