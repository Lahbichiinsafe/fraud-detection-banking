""" Script de chargement des donnees pour le projet de detection de fraude"""

import random
import numpy as np
import pandas as pd
from faker import Faker
from sqlalchemy import create_engine, text




DB_CONFIG = {
    'user': 'postgres',
    'password': 'insafe123',
    'host': 'localhost',
    'port': '5432',
    'database': 'fraud_detection',
}

CSV_PATH = r'C:\Users\insaf\Desktop\Documents\projet-fraud-detection\creditcard.csv'

N_CLIENTS = 5000
N_MARCHANDS = 500
DATE_DEBUT = '2024-01-01'
DATE_FIN = '2024-12-31'

# Reproductibilite
random.seed(42)
np.random.seed(42)
Faker.seed(42)
fake = Faker('fr_FR')



def get_engine():
    """Cree le moteur SQLAlchemy connecte a la base fraud_detection."""
    url = (
        f"postgresql+pg8000://{DB_CONFIG['user']}:{DB_CONFIG['password']}"
        f"@{DB_CONFIG['host']}:{DB_CONFIG['port']}/{DB_CONFIG['database']}"
    )
    return create_engine(url, client_encoding='utf8')



def charger_csv(path):
    #Lit le CSV Kaggle et retourne un DataFrame
    print(f"Lecture du fichier {path}")
    df = pd.read_csv(path)
    taux_fraude = df['Class'].mean() * 100
    print(f"  {len(df):,} transactions chargees")
    print(f"  {df['Class'].sum()} fraudes ({taux_fraude:.3f}%)")
    return df




def generer_clients(n):
    #Genere une dimension client realiste
    print(f"Generation de {n} clients")

    segments = ['Particulier', 'Premium', 'Patrimonial', 'Jeune Actif', 'Etudiant']
    poids_segments = [0.50, 0.20, 0.10, 0.15, 0.05]

    villes = [
        'Paris', 'Lyon', 'Marseille', 'Toulouse', 'Nice', 'Nantes',
        'Strasbourg', 'Bordeaux', 'Lille', 'Rennes', 'Montpellier', 'Reims',
    ]

    df = pd.DataFrame({
        'client_id': range(1, n + 1),
        'age': np.clip(np.random.normal(42, 14, size=n).astype(int), 18, 90),
        'genre': np.random.choice(['F', 'M'], size=n),
        'pays': 'France',
        'ville': np.random.choice(villes, size=n),
        'segment_client': np.random.choice(segments, size=n, p=poids_segments),
        'date_ouverture_compte': [
            fake.date_between(start_date='-20y', end_date='-1m') for _ in range(n)
        ],
    })
    return df


def generer_marchands(n):
    #Genere une dimension marchand
    print(f"Generation de {n} marchands")

    categories = [
        'Alimentation', 'Restauration', 'E-commerce', 'Carburant', 'Voyages',
        'Mode', 'Electronique', 'Sante', 'Loisirs', 'Transport',
        'Hotellerie', 'Services', 'Retrait DAB',
    ]

    pays = ['France', 'Espagne', 'Allemagne', 'Italie', 'Belgique', 'USA', 'UK']
    poids_pays = [0.70, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05]

    df = pd.DataFrame({
        'marchand_id': range(1, n + 1),
        'nom_marchand': [fake.company() for _ in range(n)],
        'categorie': np.random.choice(categories, size=n),
        'pays_marchand': np.random.choice(pays, size=n, p=poids_pays),
    })
    return df


def generer_dim_temps(date_debut, date_fin):
    #Genere la dimension temps (une ligne par jour)
    print(f"Generation de la dimension temps de {date_debut} a {date_fin}")

    dates = pd.date_range(start=date_debut, end=date_fin, freq='D')
    df = pd.DataFrame({
        'date_id': range(1, len(dates) + 1),
        'date_complete': dates,
        'annee': dates.year,
        'mois': dates.month,
        'jour': dates.day,
        'jour_semaine': dates.day_name(),
        'est_weekend': dates.dayofweek >= 5,
    })
    return df




def enrichir_transactions(df_csv, n_clients, n_marchands, df_temps):
    #Associe a chaque transaction un client, un marchand et une date
    print(f"Enrichissement de {len(df_csv):,} transactions")
    n = len(df_csv)

    types_transaction = ['Paiement CB', 'Retrait DAB', 'Virement', 'Paiement en ligne']
    poids_types = [0.60, 0.15, 0.10, 0.15]

    canaux = ['Physique', 'En ligne', 'Mobile']
    poids_canaux = [0.45, 0.35, 0.20]

    df = pd.DataFrame({
        'transaction_id': range(1, n + 1),
        'client_id': np.random.randint(1, n_clients + 1, size=n),
        'marchand_id': np.random.randint(1, n_marchands + 1, size=n),
        'date_id': np.random.randint(1, len(df_temps) + 1, size=n),
        'montant': df_csv['Amount'].values,
        'devise': 'EUR',
        'type_transaction': np.random.choice(types_transaction, size=n, p=poids_types),
        'canal': np.random.choice(canaux, size=n, p=poids_canaux),
        'est_fraude': df_csv['Class'].astype(bool).values,
    })

    # Construction d'un timestamp = date + heure aleatoire dans la journee
    df = df.merge(df_temps[['date_id', 'date_complete']], on='date_id', how='left')
    secondes_aleatoires = pd.to_timedelta(np.random.randint(0, 86400, size=n), unit='s')
    df['timestamp_transaction'] = df['date_complete'] + secondes_aleatoires
    df = df.drop(columns=['date_complete'])

    return df



def charger_dans_postgres(engine, df_clients, df_marchands, df_temps, df_trans):
    #Insere tous les DataFrames dans PostgreSQL
    print("Chargement dans PostgreSQL")

    # Vidage prealable pour rendre le script idempotent
    with engine.begin() as conn:
        conn.execute(text(
            "TRUNCATE TABLE fait_transaction, dim_client, dim_marchand, dim_temps "
            "RESTART IDENTITY CASCADE;"
        ))

    print("  dim_client")
    df_clients.to_sql('dim_client', engine, if_exists='append', index=False)

    print("  dim_marchand")
    df_marchands.to_sql('dim_marchand', engine, if_exists='append', index=False)

    print("  dim_temps")
    df_temps.to_sql('dim_temps', engine, if_exists='append', index=False)

    print("  fait_transaction (peut prendre 1 a 2 minutes)")
    df_trans.to_sql(
        'fait_transaction', engine,
        if_exists='append', index=False,
        chunksize=5000, method='multi',
    )




def main():
    df_csv = charger_csv(CSV_PATH)

    df_clients = generer_clients(N_CLIENTS)
    df_marchands = generer_marchands(N_MARCHANDS)
    df_temps = generer_dim_temps(DATE_DEBUT, DATE_FIN)

    df_trans = enrichir_transactions(
        df_csv,
        n_clients=len(df_clients),
        n_marchands=len(df_marchands),
        df_temps=df_temps,
    )

    engine = get_engine()
    charger_dans_postgres(engine, df_clients, df_marchands, df_temps, df_trans)

    print("Pipeline termine")


if __name__ == '__main__':
    main()