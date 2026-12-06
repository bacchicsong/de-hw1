{{ config(
    materialized='incremental',
    unique_key='time',
    incremental_strategy='delete+insert'
) }}

with batch as (
    select
        time,
        temperature_2m,
        relative_humidity_2m,
        precipitation,
        wind_speed_10m,
        batch_id
    from {{ source('stg', 'forecast_hourly') }}
    where batch_id = '{{ var("batch_id") }}'
      and temperature_2m is not null
)

select
    batch.time,
    batch.temperature_2m,
    batch.relative_humidity_2m,
    batch.precipitation,
    batch.wind_speed_10m,
    batch.batch_id,
    current_timestamp as updated_at
from batch
{% if is_incremental() %}
left join {{ this }} as existing
    on existing.time = batch.time
where existing.time is null
   or existing.temperature_2m is distinct from batch.temperature_2m
   or existing.relative_humidity_2m is distinct from batch.relative_humidity_2m
   or existing.precipitation is distinct from batch.precipitation
   or existing.wind_speed_10m is distinct from batch.wind_speed_10m
{% endif %}
