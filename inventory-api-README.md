# Inventory Management REST API

A Spring Boot REST API for managing products, categories and stock levels, backed by PostgreSQL. Runs against a local database for development and against AWS RDS in the cloud.

## Features
- CRUD for products and categories
- Stock adjustment endpoint (add or remove stock, never below zero)
- Search and filter by name, category, price range and low stock, with pagination and sorting
- Request validation and consistent JSON error responses
- Unit tests (service layer) and web-layer tests (controllers)

## Tech stack
Java 21, Spring Boot 3, Spring Data JPA / Hibernate, PostgreSQL, AWS RDS, Maven, Postman

## Architecture
```mermaid
flowchart LR
    Client["Client / Postman"] -->|"HTTP + JSON"| Controller["Controller layer"]
    Controller --> Service["Service layer<br/>business logic"]
    Service --> Repo["Repository layer<br/>Spring Data JPA + Hibernate"]
    Repo -->|"JDBC"| Local[("Local PostgreSQL<br/>development")]
    Repo -->|"JDBC over SSL"| RDS[("AWS RDS PostgreSQL<br/>ap-southeast-2")]
```

## Project structure
```
src/main/java/com/example/inventory/
  controller/   REST endpoints
  service/      business logic
  repository/   database access (Spring Data JPA)
  model/        JPA entities (Product, Category)
  dto/          request and response objects
  exception/    custom exceptions and global error handler
```

## Run locally
```bash
bash scripts/setup-db.sh      # installs PostgreSQL and creates inventory_db
mvn spring-boot:run
```
The API runs at http://localhost:8080.

## Run against AWS RDS
Database settings come from environment variables, so no credentials are stored in the repository:
```bash
export DB_URL="jdbc:postgresql://<rds-endpoint>:5432/inventory_db?sslmode=require"
export DB_USERNAME="<username>"
export DB_PASSWORD='<password>'
mvn spring-boot:run
```
RDS setup used: PostgreSQL on a `db.t4g.micro` Single-AZ instance in `ap-southeast-2`, with the security group allowing port 5432 only from my own IP address.

## Endpoints
| Method | Path | Purpose |
|---|---|---|
| POST | /api/categories | Create category |
| GET | /api/categories | List categories |
| GET | /api/categories/{id} | Get category |
| PUT | /api/categories/{id} | Update category |
| DELETE | /api/categories/{id} | Delete category (409 if it still has products) |
| POST | /api/products | Create product |
| GET | /api/products/{id} | Get product |
| GET | /api/products | Search and filter, paginated |
| PUT | /api/products/{id} | Update product |
| PATCH | /api/products/{id}/stock | Add or remove stock |
| DELETE | /api/products/{id} | Delete product |

Search parameters (all optional): `name`, `categoryId`, `minPrice`, `maxPrice`, `maxQuantity`, `page`, `size`, `sort` (for example `sort=price,desc`).

## Example requests
```json
POST /api/categories
{ "name": "Electronics", "description": "Gadgets and devices" }
```
```json
POST /api/products
{ "name": "Laptop", "description": "14 inch", "price": 899.99, "quantity": 20, "categoryId": 1 }
```
```json
PATCH /api/products/1/stock
{ "change": -3 }
```

## Error format
```json
{ "timestamp": "...", "status": 400, "error": "Validation failed", "fieldErrors": { "price": "Price cannot be negative" } }
```
| Status | Meaning |
|---|---|
| 400 | Invalid input or malformed JSON |
| 404 | Product or category not found |
| 409 | Conflict: duplicate category, insufficient stock, category still in use |

## Tests
```bash
mvn test
```
- `ProductServiceTest`: business-logic unit tests with mocked repositories
- `ProductControllerTest`: MockMvc tests for status codes, validation and error JSON

Neither needs a running database.

## API testing with Postman
Export the collection to `docs/postman-collection.json` and import it into Postman to run every request.

## Security notes
- No credentials in the repository; database settings come from environment variables
- The RDS security group allows connections only from a single IP address
- Input is validated before it reaches the database

## Cost notes
Developed on the AWS Free plan. A small RDS instance bills for as long as it exists, so it is deleted after testing. Local development uses a free local PostgreSQL.

## Possible improvements
Authentication and authorization, Flyway database migrations, integration tests with Testcontainers, Docker, and deployment to AWS EC2 with Terraform and GitHub Actions.
