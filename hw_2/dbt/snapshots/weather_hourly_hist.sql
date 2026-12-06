{% snapshot weather_hourly_hist %}

{{
    config(
        target_schema='ods',
        unique_key='time',
        strategy='check',
        check_cols=['temperature_2m', 'relative_humidity_2m', 'precipitation', 'wind_speed_10m'],
    )
}}

select
    time,
    temperature_2m,
    relative_humidity_2m,
    precipitation,
    wind_speed_10m,
    batch_id
from {{ ref('weather_hourly') }}

{% endsnapshot %}
