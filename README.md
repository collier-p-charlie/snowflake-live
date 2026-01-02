# Snowflake Live

This repository contains a baseline **dbt** project for the **Snowflake**.
It also contains _database administration_ scripts which detail the setup of any **Snowflake** specific entities, e.g. _tables_, _databases_ or _snowpipes_.
This is done using the _database migration tool_ [Liquibase](https://www.liquibase.com).

- [Prerequisites](#prerequisites)
- [Local Development](#local-development)
- [SqlFluff](#sqlfluff)
- [Liquibase](#liquibase)
- [Liquibase Orchestration](#liquibase-orchestration)


## Prerequisites

This repository depends on the following requirements:
- [Python](https://www.python.org) of version `>=3.13` for code execution.

Please ensure these are installed before continuing with _local development_ setup.
Requirements such as _linting_ tools are installed through `uv sync` and are present in the [pyproject.toml](pyproject.toml).


## Local Development

If this is the first time using this repository, the following steps will help to get your development environment setup.
This project uses [uv](https://docs.astral.sh/uv/) for **Python** _package management_, which can be installed on **macOS** using `brew`.
If you do not have a _virtual environment_ created, run the command

```bash
# NB: this only works on UNIX-based systems
uv venv && source uv .venv/bin/activate
```

in **terminal** to create a [.venv]() virtual environment directory, which will be activated from the `source` command.
The **Python** requirements of the project are contained within the [pyproject.toml](pyproject.toml),
and the [uv.lock](uv.lock) ensures consistent and reproducible installations across different environments.
Running the command

```bash
uv sync --all-extras
```

will install all required dependencies.

This project uses [pre-commit](https://pre-commit.com) for automatic _linting_, _formatting_ and _file_ checks.
The current configuration of this can be found [here](.pre-commit-config.yaml).
To set up **pre-commit** to work with **git**, we need to run the following:

```bash
pre-commit install
```

Then everytime we _commit_ in **git**, those _hooks_ will execute and check relevant repository fields.
Some of the **pre-commit** tools currently in use are the following:
- Custom checks to ensure correct _branch naming conventions_;
- Custom checks to ensure **JSON** and **YAML** is correctly formatted, _shebangs_ are executable, etc.


## SqlFluff

For **SQL** linting, we can run the following commands:

```bash
sqlfluff lint $PATH  # e.g. dbt/
sqlfluff fix $PATH [--check]  # auto-formatting
```

This needs to be run from the _root_ of the repository to pick up the settings in [pyproject.toml](pyproject.toml).


## Liquibase

We use [liquibase](https://www.liquibase.com) as a _database migration tool_ within **Snowflake**.
Indeed, any **SQL** we wish to run within **Snowflake** should be handled within this tool; it is a way to _source control_ these changes.
The settings and configurations are all within the [migrations](migrations) directory.
The [setup](migrations/setup) script details the prerequisite **SQL** that needs to be run; this is to create the **user**, **database**, **schema**, _personal access token_ **PAT**, and relevant _network policy_ to allow this user to connect to **Snowflake** via **GitHub action** _runners_.

Within the [sql](migrations/sql) folder is where we find the _migration_ **SQL** scripts. 
The documentation for **Liquibase** is fairly self-contained, however below is a general overview of how to utilise it.
We create _changesets_ which are simply **SQL** files containing the **SQL** we wish to execute on **Snowflake**.
For example, we create a file [0001-setup-demo-tables](migrations/sql/0001-setup-demo-tables.sql) which will contain the relevant **SQL** for setting up a _database table_.
The general format of this file is as follows:

```sql
-- liquibase formatted sql  # required at top of the file

-- changeset ccollier:create_db
-- comment: create demo database
CREATE DATABASE demo_prod;
-- rollback DROP DATABASE demo_prod;

-- ignoreLines:start
DESC DATABASE demo_prod;
-- ignoreLines:end
```

Each `changeset` is simply a set of executable **SQL**; we can either run them in their own _changeset_ or together.
We must ensure we end the **SQL** with the `;` termination character; it is recommended to also include a `--rollback` so **liquibase** knows what to do on rollback.
A _changeset_ is uniquely identified by its `<auther>:<id>` tag and the file exists within.
Note that we can use the `--ignoreLines` to have **SQL** present in our files that will not be executed.

**Liquibase** stores all _changelog_ updates in the following table:

```sql
SELECT *
FROM liquibase.changelog.databasechangelog
```

The **database** and **schema** here are defined within the [setup](migrations/setup/0000-github-auth-setup.sql) file and are passed as environment variables from the **GitHub** repository.
Note that after a _changeset_ is successfully executed, we cannot edit it as the _checksum_ validation will fail.
We simply have to add a new _changeset_. 
If we create a _syntax_ error, the `liquibase update` would fail on that changeset and we can change it without an issue.
It is only after successful completion does the _changeset_ _checksum_ update in that changelog table.
Note there is also a `databasechangeloglock` table for _locking_.
We can create general comments which are ignored by **Liquibase** as usual in **SQL** with `--`.
If we wish to comment on a _changeset_, we simply add `--comment: <>` within the changeset.


### Liquibase Orchestration

The **GitHub** _action_ responsible for orchestrating **Liquibase** can be found [here](.github/workflows/snowflake-changeset.yaml).
It is responsible for installing **Liquibase** and its dependencies (such as **Java** and the **Snowflake** _driver_).
At _pull request_ time, it will simply run 

```bash
liquibase validate
liquibase updateSql
```

which are simply validation checks, and will print the **SQL** that it would execute.
Once the **PR** is closed and pushed, we run

```bash
liquibase update
liquibase tag <tag>
```

The `update` command executes the new _changesets_ (or the ones up for retry with no log in the **databasechangelog** table).
We use the project _version_ from [pyproject.toml](pyproject.toml) for tagging the updates; this allows us to _roll back_ if necessary.
There are checks in place to ensure that the project version and **CHANGELOG** are updated with every **PR** to ensure no overwriting.
