from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.routers import auth, catalogos, cuentas

app = FastAPI(title="TP2 - Cuenta de Ahorros")

# El frontend de Vite corre en el puerto 5173 durante el desarrollo.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://127.0.0.1:5173"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(cuentas.router)
app.include_router(catalogos.router)


@app.get("/api/salud")
def salud():
    return {"estado": "ok"}
