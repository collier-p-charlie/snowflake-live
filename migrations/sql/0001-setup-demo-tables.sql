-- liquibase formatted sql

-- changeset ccollier:create_db_demo_prod
CREATE DATABASE demo_prod;
-- rollback DROP DATABASE demo_prod;

-- changeset ccollier:create_schema_demo_prod_source
CREATE SCHEMA demo_prod.source;
-- rollback DROP SCHEMA demo_prod.source;

-- changeset ccollier:create_table_demo_prod_source_test
CREATE TABLE demo_prod.source.test (
    pk                      VARCHAR(128),
    column2                 VARCHAR(32),
    updated_at              TIMESTAMP
);
-- rollback DROP TABLE demo_prod.source.test;
