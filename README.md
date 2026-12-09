# Savings Account System — SQL Server

Relational database system for a **savings account with a goal-based target sub-account**, built in **Microsoft SQL Server (T-SQL)**. Academic project for the *Bases de Datos I* course at Instituto Tecnológico de Costa Rica (TEC).

> 🇪🇸 Sistema de base de datos para una cuenta de ahorros con subcuenta objetivo, desarrollado en SQL Server.

## Overview

The system models a savings account that lets a user set aside money toward a specific goal in a dedicated **target sub-account**, while keeping the main balance separate. It covers the full data layer: schema design, business rules enforced in the database, and the queries and stored procedures that drive the operations.

## What it does

- Manages a **main savings account** and one or more **goal-based target sub-accounts**.
- Records deposits, withdrawals and transfers between the main account and its sub-accounts.
- Tracks progress toward each savings goal.
- Enforces **data integrity and validation rules** at the database level (e.g. preventing invalid balances or operations).

## Tech stack

- **Microsoft SQL Server** — relational engine
- **T-SQL** — schema definition, stored procedures and queries

## Database design

- Normalized relational schema (accounts, sub-accounts, transactions, users).
- Referential integrity through primary and foreign keys.
- Business rules enforced with constraints and stored procedures.

> *The full schema and scripts are in this repository.*

## How to run

1. Open the project in **SQL Server Management Studio (SSMS)**.
2. Run the schema creation script to build the tables and relationships.
3. Run the stored-procedure / seed scripts to load the logic and sample data.
4. Execute the example queries to see the operations in action.

## Context

- **Course:** Bases de Datos I — TEC
- **Type:** Team project (2 members)
- **Focus:** Relational modeling, T-SQL, data integrity and validation.

## Author

**Kevin Barrantes Delgado** — Computer Engineering student, TEC
[LinkedIn](https://www.linkedin.com/in/kevin-barrantes-delgado-a64463252/) · [GitHub](https://github.com/KevinBD1620)
