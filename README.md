# Inventory Management REST API

Spring Boot REST API for managing products, categories and stock, backed by PostgreSQL.

## Stack
Java 21, Spring Boot, Spring Data JPA (Hibernate), PostgreSQL, Maven. AWS RDS is planned as the cloud database.

## Architecture
Client / Postman -> Controller (HTTP) -> Service (business logic) -> Repository (JPA/Hibernate) -> PostgreSQL

## Run locally
```bash
bash scripts/setup-db.sh      # installs PostgreSQL, creates inventory_db
mvn spring-boot:run
```
API runs at http://localhost:8080. Database settings are read from `DB_URL`, `DB_USERNAME`, `DB_PASSWORD` (defaults are for local development only).

## Endpoints
| Method | Path | Purpose |
|---|---|---|
| POST | /api/categories | Create category |
| GET | /api/categories | List categories |
| GET | /api/categories/{id} | Get category |
| PUT | /api/categories/{id} | Update category |
| DELETE | /api/categories/{id} | Delete category (409 if it has products) |
| POST | /api/products | Create product |
| GET | /api/products/{id} | Get product |
| GET | /api/products | Search/filter, paginated |
| PUT | /api/products/{id} | Update product |
| PATCH | /api/products/{id}/stock | Add/remove stock |
| DELETE | /api/products/{id} | Delete product |

Search parameters (all optional): `name`, `categoryId`, `minPrice`, `maxPrice`, `maxQuantity`, `page`, `size`, `sort` (e.g. `sort=price,desc`).

## Example requests
Create a category:
```json
POST /api/categories
{ "name": "Electronics", "description": "Gadgets and devices" }
```
Create a product:
```json
POST /api/products
{ "name": "Laptop", "description": "14 inch", "price": 899.99, "quantity": 20, "categoryId": 1 }
```
Adjust stock (use a negative number to remove):
```json
PATCH /api/products/1/stock
{ "change": -3 }
```

## Error format
```json
{ "timestamp": "...", "status": 400, "error": "Validation failed", "fieldErrors": { "price": "Price cannot be negative" } }
```
Status codes: 400 invalid input, 404 not found, 409 conflict (duplicate category, insufficient stock, category in use).


## Deployment
See [DEPLOYMENT.md](DEPLOYMENT.md).
