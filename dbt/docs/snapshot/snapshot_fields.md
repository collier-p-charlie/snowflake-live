{% docs field__dbt_scd_id %}
A _unique_ identifier for each version of a record in the _snapshot_.
This **ID** is a _hash_ generated from the columns in `unique_key` and the `updated_at` field.
It is used internally by **dbt** to detect changes in source data and manage _version history_ under _slowly changing dimension_ **type 2** logic.
{% enddocs %}

{% docs field__dbt_updated_at %}
The _timestamp_ representing when the source record was last updated.
This value is taken from the column defined as `updated_at` in the snapshot configuration.
It is used by **dbt** to determine whether a record has changed since the last snapshot run.
{% enddocs %}

{% docs field__dbt_valid_from %}
The _timestamp_ indicating when this version of the record became valid in the data warehouse.
This is automatically set by **dbt** when a new version of a record is inserted into the snapshot table.
{% enddocs %}

{% docs field__dbt_valid_to %}
The _timestamp_ indicating when this version of the record was superseded by a newer version.
If the value is **NULL**, it means the record is currently the latest, and thus still _valid_.
{% enddocs %}
