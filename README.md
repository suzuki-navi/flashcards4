# Flashcards Application

## Getting Started

### Prerequisites
- Docker
- Docker Compose

### Running the Application

1. Copy the environment variables:
```bash
cp .env.example .env
```

2. Start the services:
```bash
docker-compose up --build
```

3. Access the API:
- Health check: http://localhost:3000/api/health
- API root: http://localhost:3000/

### Services
- **Backend API**: Port 3000
- **MySQL Database**: Port 3306

### Project Structure
```
flashcards4/
├── backend/          # Node.js Express API
│   ├── src/          # Source code
│   ├── db/           # Database initialization scripts
│   ├── Dockerfile
│   └── package.json
├── frontend/         # (To be implemented)
├── docker-compose.yml
└── .env.example
```
