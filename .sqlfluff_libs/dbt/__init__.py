"""Lint-time stubs for dbt cross-database macros used in models (not used by dbt itself)."""


def date_spine(datepart, start_date, end_date):
    return "select cast(null as datetime) as date_{}".format(datepart)
