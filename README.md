### Populate an empty database:
```
psql -U postgres -d hs-gacha -f schema.sql
```

### Initialize and enter a .venv
```
cd db
py -3.12 -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

### Run the server
```
cd backend
uvicorn app.main:app --host 127.0.0.1 --port 8000 --reload
```

#### Check that it's running
```
curl http://127.0.0.1:8000/health
```