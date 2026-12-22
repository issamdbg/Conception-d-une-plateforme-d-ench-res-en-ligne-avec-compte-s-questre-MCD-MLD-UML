-- ============================================================================
-- SCHEMA RELATIONNEL 3NF — PLATEFORME DE VENTE AUX ENCHERES AVEC COMPTE SEQUESTRE
-- Projet CSI | EMSI 3e annee IIR (2026-2027)
-- Binome     : Issam El Boudounti & Sami El Idrissi | Encadrante : Pr Imane HADDAR
-- Alignement : Rapport corrige (Chapitre 5, 22 tables, RG01-RG22) & CVO (15 etats)
--
-- SGBD cible : PostgreSQL 14+ (execute et valide sur PostgreSQL 18).
-- Note MySQL 8+ : remplacer BIGSERIAL par BIGINT AUTO_INCREMENT, les types ENUM
-- par des definitions inline ENUM(...) et l'index unique partiel RG11 par une
-- colonne generee / trigger BEFORE INSERT/UPDATE.
-- ============================================================================

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. TYPES ENUMERES (alignes sur Dictionnaire Table 5 et CVO Chapitre 6)
-- ----------------------------------------------------------------------------
CREATE TYPE type_lot_enum AS ENUM (
    'LOT_STANDARD',
    'LOT_DE_VALEUR'
);

CREATE TYPE avis_expertise_enum AS ENUM (
    'VALIDEE',
    'REJETEE'
);

-- Exactement 15 etats CVO (Figure 4 & Table 12 du rapport corrige)
CREATE TYPE etat_enchere_enum AS ENUM (
    'Brouillon',
    'En attente expertise',
    'Rejetee',
    'Programmee',
    'Annulee',
    'En cours',
    'Prolongee',
    'Cloturee',
    'Infructueuse',
    'Adjugee',
    'Defaut de paiement',
    'Solde paye',
    'En litige',
    'Livree et payee',
    'Remboursee'
);

CREATE TYPE type_issue_enum AS ENUM (
    'ADJUGEE',
    'INFRUCTUEUSE',
    'ANNULEE'
);

CREATE TYPE statut_caution_enum AS ENUM (
    'BLOQUEE',
    'RESTITUEE',
    'SAISIE',
    'IMPUTEE'
);

CREATE TYPE statut_paiement_enum AS ENUM (
    'EN_ATTENTE',
    'VALIDE',
    'REMBOURSE'
);

CREATE TYPE statut_livraison_enum AS ENUM (
    'EN_COURS',
    'CONFIRMEE',
    'LITIGE'
);

CREATE TYPE statut_litige_enum AS ENUM (
    'OUVERT',
    'RESOLU',
    'CLOS'
);

CREATE TYPE decision_arbitrage_enum AS ENUM (
    'REMBOURSEMENT_ACHETEUR',
    'LIBERATION_VENDEUR'
);

-- ----------------------------------------------------------------------------
-- 2. HIERARCHIE UTILISATEUR (Totalite T — table mere + 4 tables filles)
-- ----------------------------------------------------------------------------
CREATE TABLE UTILISATEUR (
    idUser          BIGSERIAL    PRIMARY KEY,
    nom             VARCHAR(120) NOT NULL,
    email           VARCHAR(254) NOT NULL UNIQUE,   -- RG01, Loi 09-08
    telephone       VARCHAR(20)  NOT NULL,          -- Loi 09-08
    motDePasseHash  VARCHAR(255) NOT NULL,          -- RG01 : jamais en clair
    dateCreation    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estActif        BOOLEAN      NOT NULL DEFAULT TRUE -- RG03 : desactivation logique
);

CREATE TABLE ACHETEUR (
    idUser BIGINT PRIMARY KEY REFERENCES UTILISATEUR(idUser) ON DELETE RESTRICT
);

CREATE TABLE VENDEUR (
    idUser BIGINT      PRIMARY KEY REFERENCES UTILISATEUR(idUser) ON DELETE RESTRICT,
    rib    VARCHAR(24) NOT NULL UNIQUE              -- Loi 09-08, RG21
);

CREATE TABLE EXPERT (
    idUser     BIGINT       PRIMARY KEY REFERENCES UTILISATEUR(idUser) ON DELETE RESTRICT,
    specialite VARCHAR(100) NOT NULL
);

CREATE TABLE ADMIN (
    idUser             BIGINT      PRIMARY KEY REFERENCES UTILISATEUR(idUser) ON DELETE RESTRICT,
    niveauHabilitation VARCHAR(40) NOT NULL         -- RG02 : separation des taches
);

-- ----------------------------------------------------------------------------
-- 3. CATALOGUE, LOTS (Partition XT -> discriminant typeLot) & EXPERTISE
-- ----------------------------------------------------------------------------
CREATE TABLE CATEGORIE (
    idCategorie BIGSERIAL    PRIMARY KEY,
    libelle     VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE ARTICLE_LOT (
    idLot                  BIGSERIAL     PRIMARY KEY,
    titre                  VARCHAR(150)  NOT NULL,
    description            VARCHAR(2000) NOT NULL,   -- Loi 31-08 (Art. 29)
    photosUrl              VARCHAR(500)  NOT NULL,   -- RG05 (URI manifeste atomique)
    valeurEstimee          NUMERIC(12,2) NOT NULL CHECK (valeurEstimee > 0),
    prixReserve            NUMERIC(12,2) NOT NULL CHECK (prixReserve > 0),
    typeLot                type_lot_enum NOT NULL,   -- Discriminant MLD (RG06)
    etatUsage              VARCHAR(60),              -- Propre a LOT_STANDARD
    certificatAuthenticite VARCHAR(120),             -- Propre a LOT_DE_VALEUR
    idCategorie            BIGINT        NOT NULL REFERENCES CATEGORIE(idCategorie),
    idVendeur              BIGINT        NOT NULL REFERENCES VENDEUR(idUser),
    -- Partition XT stricte entre LOT_STANDARD et LOT_DE_VALEUR (RG06)
    CONSTRAINT chk_article_lot_partition CHECK (
        (typeLot = 'LOT_STANDARD'  AND etatUsage IS NOT NULL AND certificatAuthenticite IS NULL) OR
        (typeLot = 'LOT_DE_VALEUR' AND certificatAuthenticite IS NOT NULL AND etatUsage IS NULL)
    ),
    -- Coherence arithmetique RG13-RG14 : prixReserve >= 20 % de valeurEstimee
    CONSTRAINT chk_prix_reserve_min_caution CHECK (
        prixReserve >= ROUND(valeurEstimee * 0.20, 2)
    )
);

-- Association n:n MANDATER_EXPERT (contrainte X avec Deposer, RG09)
CREATE TABLE MANDATER_EXPERT (
    idExpert   BIGINT    NOT NULL REFERENCES EXPERT(idUser),
    idLot      BIGINT    NOT NULL REFERENCES ARTICLE_LOT(idLot),
    dateMandat TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idExpert, idLot)
);

-- Pas de UNIQUE sur idLot : re-expertise autorisee apres rejet (RG08, 0,n-1,1)
CREATE TABLE EXPERTISE (
    idExpertise      BIGSERIAL           PRIMARY KEY,
    dateExpertise    TIMESTAMP           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    avis             avis_expertise_enum NOT NULL,
    motifRejet       VARCHAR(500),
    valeurExpertisee NUMERIC(12,2),
    idLot            BIGINT              NOT NULL REFERENCES ARTICLE_LOT(idLot),
    idExpert         BIGINT              NOT NULL REFERENCES EXPERT(idUser),
    CONSTRAINT chk_expertise_motif_rejet CHECK (
        (avis = 'REJETEE' AND motifRejet IS NOT NULL AND LENGTH(TRIM(motifRejet)) > 0) OR
        (avis = 'VALIDEE' AND valeurExpertisee IS NOT NULL AND valeurExpertisee > 0)
    )
);

-- ----------------------------------------------------------------------------
-- 4. ENCHERES, INSCRIPTIONS, FAVORIS & DECISION DE CLOTURE
-- ----------------------------------------------------------------------------
CREATE TABLE ENCHERE (
    idEnchere       BIGSERIAL         PRIMARY KEY,
    dateDebut       TIMESTAMP         NOT NULL,
    dateFin         TIMESTAMP         NOT NULL,
    prixDepart      NUMERIC(12,2)     NOT NULL CHECK (prixDepart > 0),
    pasMin          NUMERIC(12,2)     NOT NULL CHECK (pasMin > 0),
    achatImmediat   NUMERIC(12,2),
    etat            etat_enchere_enum NOT NULL DEFAULT 'Brouillon',
    idLot           BIGINT            NOT NULL REFERENCES ARTICLE_LOT(idLot),
    idAdjudicataire BIGINT            REFERENCES ACHETEUR(idUser),
    -- Pas de idVendeur dans ENCHERE : evite DF transitive idEnchere -> idLot -> idVendeur (3NF)
    CONSTRAINT chk_enchere_dates CHECK (dateDebut < dateFin),
    CONSTRAINT chk_achat_immediat CHECK (achatImmediat IS NULL OR achatImmediat > prixDepart)
);

-- RG11 : une seule enchere active par lot a la fois
CREATE UNIQUE INDEX ux_enchere_active_par_lot
    ON ENCHERE (idLot)
    WHERE etat IN ('Programmee', 'En cours', 'Prolongee');

CREATE TABLE INSCRIRE_REGLEMENT (
    idAcheteur      BIGINT    NOT NULL REFERENCES ACHETEUR(idUser),
    idEnchere       BIGINT    NOT NULL REFERENCES ENCHERE(idEnchere),
    dateAcceptation TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, -- RG04, Lois 53-05/43-20
    PRIMARY KEY (idAcheteur, idEnchere)
);

-- Contrainte d'inclusion I (RG04, RG14) : Adjuger_A C Inscrire_Reglement
ALTER TABLE ENCHERE
    ADD CONSTRAINT fk_enchere_adjudicataire_inscrit
    FOREIGN KEY (idAdjudicataire, idEnchere)
    REFERENCES INSCRIRE_REGLEMENT (idAcheteur, idEnchere);

CREATE TABLE SUIVRE_FAVORI (
    idAcheteur BIGINT    NOT NULL REFERENCES ACHETEUR(idUser),
    idEnchere  BIGINT    NOT NULL REFERENCES ENCHERE(idEnchere),
    dateAjout  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (idAcheteur, idEnchere)
);

CREATE TABLE DECISION_CLOTURE (
    idDecision   BIGSERIAL       PRIMARY KEY,
    dateDecision TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    typeIssue    type_issue_enum NOT NULL,
    commentaire  VARCHAR(500),
    idEnchere    BIGINT          NOT NULL UNIQUE REFERENCES ENCHERE(idEnchere)
);

-- ----------------------------------------------------------------------------
-- 5. CAUTION SEQUESTRE (20 %), PARTITION XT DE CLOTURE & OFFRES (3NF stricte)
-- ----------------------------------------------------------------------------
CREATE TABLE CAUTION_SEQUESTRE (
    idCaution      BIGSERIAL           PRIMARY KEY,
    tauxCaution    NUMERIC(5,2)        NOT NULL DEFAULT 20.00 CHECK (tauxCaution = 20.00), -- RG13
    montantCaution NUMERIC(12,2)       NOT NULL CHECK (montantCaution > 0),
    dateVersement  TIMESTAMP           NOT NULL DEFAULT CURRENT_TIMESTAMP,
    statutCaution  statut_caution_enum NOT NULL DEFAULT 'BLOQUEE',
    idAcheteur     BIGINT              NOT NULL REFERENCES ACHETEUR(idUser),
    idEnchere      BIGINT              NOT NULL REFERENCES ENCHERE(idEnchere),
    CONSTRAINT ux_caution_acheteur_enchere UNIQUE (idAcheteur, idEnchere)
);

-- 3 tables materialisant la partition XT (RG15, RG16) sans colonnes NULL
CREATE TABLE RESTITUER_CAUTION (
    idCaution       BIGINT    PRIMARY KEY REFERENCES CAUTION_SEQUESTRE(idCaution),
    idDecision      BIGINT    NOT NULL REFERENCES DECISION_CLOTURE(idDecision),
    dateRestitution TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE SAISIR_CAUTION (
    idCaution   BIGINT       PRIMARY KEY REFERENCES CAUTION_SEQUESTRE(idCaution),
    idDecision  BIGINT       NOT NULL REFERENCES DECISION_CLOTURE(idDecision),
    motifSaisie VARCHAR(300) NOT NULL
);

CREATE TABLE IMPUTER_CAUTION (
    idCaution     BIGINT        PRIMARY KEY REFERENCES CAUTION_SEQUESTRE(idCaution),
    idDecision    BIGINT        NOT NULL REFERENCES DECISION_CLOTURE(idDecision),
    montantImpute NUMERIC(12,2) NOT NULL CHECK (montantImpute > 0)
);

-- CORRECTION 3NF : #idEnchere est SUPPRIME d'OFFRE (elimine idOffre -> idCaution -> idEnchere)
CREATE TABLE OFFRE (
    idOffre      BIGSERIAL     PRIMARY KEY,
    montantOffre NUMERIC(12,2) NOT NULL CHECK (montantOffre > 0),
    horodatage   TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP, -- Loi 43-20
    idCaution    BIGINT        NOT NULL REFERENCES CAUTION_SEQUESTRE(idCaution)
);

-- ----------------------------------------------------------------------------
-- 6. PAIEMENT DU SOLDE (80 %), LIVRAISON, LIBERATION (=) & LITIGE
-- ----------------------------------------------------------------------------
CREATE TABLE PAIEMENT_SOLDE (
    idPaiement      BIGSERIAL            PRIMARY KEY,
    montantPaiement NUMERIC(12,2)        NOT NULL CHECK (montantPaiement > 0), -- Prix final P
    montantSolde    NUMERIC(12,2)        NOT NULL CHECK (montantSolde >= 0),   -- P - montantCaution
    datePaiement    TIMESTAMP            NOT NULL DEFAULT CURRENT_TIMESTAMP,   -- <= 48 h (RG14)
    statutPaiement  statut_paiement_enum NOT NULL DEFAULT 'EN_ATTENTE',
    idEnchere       BIGINT               NOT NULL UNIQUE REFERENCES ENCHERE(idEnchere),
    CONSTRAINT chk_solde_le_paiement CHECK (montantSolde <= montantPaiement)
);

CREATE TABLE LIVRAISON (
    idLivraison      BIGSERIAL             PRIMARY KEY,
    adresseLivraison VARCHAR(255)          NOT NULL, -- Loi 09-08
    statutLivraison  statut_livraison_enum NOT NULL DEFAULT 'EN_COURS',
    dateConfirmation TIMESTAMP,
    idEnchere        BIGINT                NOT NULL UNIQUE REFERENCES ENCHERE(idEnchere)
);

-- Contrainte d'egalite (=, RG21) : aucune liberation sans confirmation livreur
CREATE TABLE LIBERATION_SEQUESTRE (
    idLivraison             BIGINT       PRIMARY KEY REFERENCES LIVRAISON(idLivraison),
    idPaiement              BIGINT       NOT NULL UNIQUE REFERENCES PAIEMENT_SOLDE(idPaiement),
    dateConfirmationLivreur TIMESTAMP    NOT NULL,
    dateLiberationFonds     TIMESTAMP    NOT NULL,
    referenceVirement       VARCHAR(120) NOT NULL UNIQUE
);

CREATE TABLE LITIGE (
    idLitige          BIGSERIAL               PRIMARY KEY,
    dateOuverture     TIMESTAMP               NOT NULL DEFAULT CURRENT_TIMESTAMP,
    motifLitige       VARCHAR(500)            NOT NULL, -- RG22
    statutLitige      statut_litige_enum      NOT NULL DEFAULT 'OUVERT',
    decisionArbitrage decision_arbitrage_enum,
    dateDecision      TIMESTAMP,
    idLivraison       BIGINT                  NOT NULL UNIQUE REFERENCES LIVRAISON(idLivraison),
    idPlaignant       BIGINT                  NOT NULL REFERENCES UTILISATEUR(idUser),
    idAdmin           BIGINT                  REFERENCES ADMIN(idUser),
    CONSTRAINT chk_litige_decision CHECK (
        (statutLitige = 'OUVERT' AND decisionArbitrage IS NULL) OR
        (statutLitige IN ('RESOLU', 'CLOS') AND decisionArbitrage IS NOT NULL AND idAdmin IS NOT NULL AND dateDecision IS NOT NULL)
    )
);

-- ----------------------------------------------------------------------------
-- 7. TRIGGERS D'INTEGRITE METIER (RG09, RG15-RG16, RG20)
-- ----------------------------------------------------------------------------

-- RG09 (Contrainte X) : un expert ne peut ni etre mandate ni expertiser son propre lot
CREATE OR REPLACE FUNCTION fn_check_expert_impartial()
RETURNS TRIGGER AS $$
DECLARE
    v_vendeur BIGINT;
BEGIN
    SELECT idVendeur INTO v_vendeur FROM ARTICLE_LOT WHERE idLot = NEW.idLot;
    IF v_vendeur = NEW.idExpert THEN
        RAISE EXCEPTION 'RG09 violee : l''expert % ne peut pas evaluer son propre lot %', NEW.idExpert, NEW.idLot;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_mandater_expert_impartial
    BEFORE INSERT OR UPDATE ON MANDATER_EXPERT
    FOR EACH ROW EXECUTE FUNCTION fn_check_expert_impartial();

CREATE TRIGGER trg_expertise_impartiale
    BEFORE INSERT OR UPDATE ON EXPERTISE
    FOR EACH ROW EXECUTE FUNCTION fn_check_expert_impartial();

-- RG20 (Anti shill bidding) : le vendeur ne peut pas verser de caution / encherir sur son lot
CREATE OR REPLACE FUNCTION fn_check_anti_shill_bidding()
RETURNS TRIGGER AS $$
DECLARE
    v_vendeur BIGINT;
BEGIN
    SELECT a.idVendeur INTO v_vendeur
    FROM ENCHERE e
    JOIN ARTICLE_LOT a ON a.idLot = e.idLot
    WHERE e.idEnchere = NEW.idEnchere;
    IF v_vendeur = NEW.idAcheteur THEN
        RAISE EXCEPTION 'RG20 violee : le vendeur % ne peut pas encherir sur son propre lot (enchere %)', NEW.idAcheteur, NEW.idEnchere;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_anti_shill_caution
    BEFORE INSERT OR UPDATE ON CAUTION_SEQUESTRE
    FOR EACH ROW EXECUTE FUNCTION fn_check_anti_shill_bidding();

-- RG15-RG16 (Partition XT) : exclusivite stricte entre Restituer, Saisir et Imputer
CREATE OR REPLACE FUNCTION fn_check_partition_caution()
RETURNS TRIGGER AS $$
DECLARE
    v_count INT;
BEGIN
    SELECT
        (SELECT COUNT(*) FROM RESTITUER_CAUTION WHERE idCaution = NEW.idCaution) +
        (SELECT COUNT(*) FROM SAISIR_CAUTION    WHERE idCaution = NEW.idCaution) +
        (SELECT COUNT(*) FROM IMPUTER_CAUTION   WHERE idCaution = NEW.idCaution)
    INTO v_count;
    IF v_count > 0 THEN
        RAISE EXCEPTION 'Partition XT violee (RG15/RG16) : la caution % dispose deja d''une decision de cloture', NEW.idCaution;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_xt_restituer
    BEFORE INSERT ON RESTITUER_CAUTION
    FOR EACH ROW EXECUTE FUNCTION fn_check_partition_caution();

CREATE TRIGGER trg_xt_saisir
    BEFORE INSERT ON SAISIR_CAUTION
    FOR EACH ROW EXECUTE FUNCTION fn_check_partition_caution();

CREATE TRIGGER trg_xt_imputer
    BEFORE INSERT ON IMPUTER_CAUTION
    FOR EACH ROW EXECUTE FUNCTION fn_check_partition_caution();

-- Index de performance utiles (lecture des offres et suivi par etat)
CREATE INDEX idx_offre_caution_horodatage ON OFFRE (idCaution, horodatage DESC);
CREATE INDEX idx_enchere_etat_datefin     ON ENCHERE (etat, dateFin);
CREATE INDEX idx_expertise_lot            ON EXPERTISE (idLot, dateExpertise DESC);

COMMIT;
