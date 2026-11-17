-- Busca textual sem diferenciar acentos ("onibus" encontra "Ônibus", "joao" encontra "João").
-- As consultas aplicam unaccent(lower(coluna)) LIKE unaccent(padrão); ver Paging.containsIgnoringAccents.
CREATE EXTENSION IF NOT EXISTS unaccent;
