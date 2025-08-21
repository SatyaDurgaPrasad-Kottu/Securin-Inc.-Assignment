from fastapi import FastAPI, HTTPException, Query
from pydantic import BaseModel
from typing import List, Optional, Dict
from sqlalchemy import create_engine, Column, Integer, String, Float, Text, JSON
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker

DATABASE_URL = "sqlite:///./recipes.db"

engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)
Base = declarative_base()


class Recipe(Base):
    __tablename__ = "recipes"

    id = Column(Integer, primary_key=True, index=True)
    continent = Column(String(100))
    country_state = Column(String(50))
    cuisine = Column(String(100))
    title = Column(String(200))
    url = Column(String(300))
    rating = Column(Float)
    total_time = Column(Integer)
    prep_time = Column(Integer)
    cook_time = Column(Integer)
    description = Column(Text)
    serves = Column(String(50))
    ingredients = Column(JSON)
    instructions = Column(JSON)
    nutrients = Column(JSON)


Base.metadata.create_all(bind=engine)


class RecipeCreate(BaseModel):
    continent: str
    country_state: str
    cuisine: str
    title: str
    url: str
    rating: Optional[float]
    total_time: Optional[int]
    prep_time: Optional[int]
    cook_time: Optional[int]
    description: Optional[str]
    serves: Optional[str]
    ingredients: List[str]
    instructions: List[str]
    nutrients: Dict[str, str]


class RecipeResponse(RecipeCreate):
    id: int

    class Config:
        orm_mode = True


app = FastAPI(title="Recipe API")


@app.post("/api/recipes", response_model=RecipeResponse)
def add_recipe(recipe: RecipeCreate):
    db = SessionLocal()
    db_recipe = Recipe(**recipe.dict())
    db.add(db_recipe)
    db.commit()
    db.refresh(db_recipe)
    db.close()
    return db_recipe


@app.get("/api/recipes", response_model=List[RecipeResponse])
def list_recipes(skip: int = 0, limit: int = 10):
    db = SessionLocal()
    recipes = db.query(Recipe).offset(skip).limit(limit).all()
    db.close()
    return recipes


@app.get("/api/recipes/search", response_model=List[RecipeResponse])
def search_recipes(
    title: Optional[str] = Query(None),
    cuisine: Optional[str] = Query(None),
    country_state: Optional[str] = Query(None),
):
    db = SessionLocal()
    query = db.query(Recipe)
    if title:
        query = query.filter(Recipe.title.ilike(f"%{title}%"))
    if cuisine:
        query = query.filter(Recipe.cuisine.ilike(f"%{cuisine}%"))
    if country_state:
        query = query.filter(Recipe.country_state.ilike(f"%{country_state}%"))
    results = query.all()
    db.close()
    return results
