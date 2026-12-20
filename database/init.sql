-- YouTube AI Media Network: esquema inicial.
-- Este archivo se ejecuta automáticamente SOLO cuando PostgreSQL crea
-- un volumen de datos vacío por primera vez.

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS niches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    slug VARCHAR(60) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS channels (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    niche_id UUID NOT NULL REFERENCES niches(id),
    slug VARCHAR(60) NOT NULL UNIQUE,
    display_name VARCHAR(160) NOT NULL,
    language_code VARCHAR(10) NOT NULL DEFAULT 'es',
    youtube_channel_id VARCHAR(100),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    editorial_guidelines JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS trends (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    niche_id UUID NOT NULL REFERENCES niches(id),
    topic VARCHAR(300) NOT NULL,
    source_name VARCHAR(120),
    source_url TEXT,
    score NUMERIC(5,2) CHECK (score BETWEEN 0 AND 100),
    evidence JSONB NOT NULL DEFAULT '{}'::jsonb,
    status VARCHAR(30) NOT NULL DEFAULT 'detected'
        CHECK (status IN ('detected', 'selected', 'rejected', 'used')),
    discovered_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS content_ideas (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    channel_id UUID NOT NULL REFERENCES channels(id),
    trend_id UUID REFERENCES trends(id) ON DELETE SET NULL,
    format VARCHAR(20) NOT NULL CHECK (format IN ('short', 'long')),
    title VARCHAR(180) NOT NULL,
    hook TEXT NOT NULL,
    angle TEXT NOT NULL,
    outline JSONB NOT NULL DEFAULT '[]'::jsonb,
    score INTEGER NOT NULL CHECK (score BETWEEN 0 AND 100),
    editorial_note TEXT,
    status VARCHAR(30) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'approved', 'rejected', 'scripted', 'produced', 'published')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS research_sources (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    idea_id UUID NOT NULL REFERENCES content_ideas(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    url TEXT NOT NULL,
    publisher VARCHAR(200),
    accessed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    notes TEXT,
    reliability VARCHAR(30) NOT NULL DEFAULT 'unverified'
        CHECK (reliability IN ('primary', 'reliable_secondary', 'unverified'))
);

CREATE INDEX IF NOT EXISTS idx_content_ideas_channel_status
    ON content_ideas(channel_id, status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_trends_niche_score
    ON trends(niche_id, score DESC, discovered_at DESC);

-- Nichos iniciales.
INSERT INTO niches (slug, name, description) VALUES
('historia', 'Historia y misterios', 'Historia documentada, civilizaciones, enigmas y biografías.'),
('ciencia', 'Ciencia y curiosidades', 'Ciencia, espacio, naturaleza y fenómenos explicados.'),
('tecnologia', 'Tecnología e inteligencia artificial', 'IA, tecnología, tutoriales y automatización.'),
('novelas-ligeras', 'Novelas ligeras', 'Reseñas, análisis, recomendaciones y cultura editorial.')
ON CONFLICT (slug) DO NOTHING;

-- Canales iniciales. Los nombres son provisionales.
INSERT INTO channels (niche_id, slug, display_name, language_code, editorial_guidelines)
SELECT id, 'historia', 'Historia y Misterios', 'es',
       '{"originality":"Crear análisis y narración originales; verificar afirmaciones históricas.","rights":"No reutilizar documentales ni material protegido sin licencia."}'::jsonb
FROM niches WHERE slug = 'historia'
ON CONFLICT (slug) DO NOTHING;

INSERT INTO channels (niche_id, slug, display_name, language_code, editorial_guidelines)
SELECT id, 'ciencia', 'Ciencia y Curiosidades', 'es',
       '{"originality":"Explicar conceptos con claridad y fuentes científicas fiables.","rights":"Preferir material propio, dominio público o licenciado."}'::jsonb
FROM niches WHERE slug = 'ciencia'
ON CONFLICT (slug) DO NOTHING;

INSERT INTO channels (niche_id, slug, display_name, language_code, editorial_guidelines)
SELECT id, 'tecnologia', 'Tecnología e IA', 'es',
       '{"originality":"Priorizar demostraciones, pruebas y explicaciones propias; verificar actualidad.","rights":"No presentar resultados sintéticos como pruebas reales."}'::jsonb
FROM niches WHERE slug = 'tecnologia'
ON CONFLICT (slug) DO NOTHING;

INSERT INTO channels (niche_id, slug, display_name, language_code, editorial_guidelines)
SELECT id, 'novelas-ligeras', 'Novelas Ligeras', 'es',
       '{"originality":"Reseñas y análisis críticos originales.","rights":"No reproducir capítulos, traducciones ni ilustraciones protegidas sin permiso."}'::jsonb
FROM niches WHERE slug = 'novelas-ligeras'
ON CONFLICT (slug) DO NOTHING;
