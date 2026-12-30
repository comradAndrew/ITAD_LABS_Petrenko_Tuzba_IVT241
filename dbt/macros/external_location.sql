{% macro external_location(relation, config) %}
  {% set tags = config.get('tags', []) %}
  {% set dataset_slug = 'listings' %}
  {% set source_date = var('source_ingested_on') %}
  {% if 'staging' in tags %}
    {{ return('s3://staging/' ~ dataset_slug ~ '/source_ingested_on=' ~ source_date ~ '/' ~ relation.identifier ~ '.parquet') }}
  {% elif 'mart' in tags %}
    {{ return('s3://mart/' ~ dataset_slug ~ '/source_ingested_on=' ~ source_date ~ '/' ~ relation.identifier ~ '.parquet') }}
  {% else %}
    {{ exceptions.raise_compiler_error('External dbt model must have either the staging or mart tag.') }}
  {% endif %}
{% endmacro %}