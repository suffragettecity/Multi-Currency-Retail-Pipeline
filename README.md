```
Multi-Currency-Retail-Pipeline/
├── ingestion/             # loads Bronze
├── sql/
│   ├── init/
│   └── checks/
│       ├── bronze_check.sql
│       └── silver_check.sql    
├── transform/              # builds Silver and Gold
├── data/
├── .env
├── .env.example
├── .gitignore
├── compose.yml
├── Docker
├── requirements.txt
├── requirements-dbt.txt   
├── LICENCE 
└── README.md
```