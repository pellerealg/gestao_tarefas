CREATE TABLE colaboradores (
    id_colaborador SERIAL PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    senha VARCHAR(100) NOT NULL,
    ativo BOOLEAN NOT NULL
);

CREATE TABLE categorias (
    id_categoria SERIAL PRIMARY KEY,
    nome VARCHAR(60) NOT NULL UNIQUE,
    descricao VARCHAR(200)
);

CREATE TABLE tarefas (
    id_tarefa SERIAL PRIMARY KEY,
    id_colaborador INTEGER NOT NULL,
    id_categoria INTEGER NOT NULL,
    titulo VARCHAR(150) NOT NULL,
    descricao TEXT,
    data_agendamento DATE NOT NULL,
    prazo_entrega DATE NOT NULL,
    status VARCHAR(20) NOT NULL,
    data_criacao TIMESTAMP,
    FOREIGN KEY (id_colaborador)
        REFERENCES colaboradores(id_colaborador),
    FOREIGN KEY (id_categoria)
        REFERENCES categorias(id_categoria),
    CHECK (prazo_entrega >= data_agendamento),
    CHECK (status IN (
        'Pendente',
        'Em andamento',
        'Concluída',
        'Cancelada'
    ))
);

CREATE TABLE historico_tarefas (
    id_historico SERIAL PRIMARY KEY,
    id_tarefa INTEGER NOT NULL,
    data_registro TIMESTAMP,
    acao VARCHAR(100),
    detalhes TEXT,
    FOREIGN KEY (id_tarefa)
        REFERENCES tarefas(id_tarefa)
);


CREATE OR REPLACE FUNCTION fn_validar_tarefa()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM colaboradores
        WHERE id_colaborador = NEW.id_colaborador
        AND ativo = TRUE
    ) THEN
        RAISE EXCEPTION
        'A tarefa deve estar vinculada a um colaborador ativo.';
    END IF;

    NEW.data_criacao := CURRENT_TIMESTAMP;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_validar_tarefa
BEFORE INSERT ON tarefas
FOR EACH ROW
EXECUTE FUNCTION fn_validar_tarefa();


CREATE OR REPLACE FUNCTION fn_registrar_historico()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO historico_tarefas
    (id_tarefa, data_registro, acao, detalhes)
    VALUES (
        NEW.id_tarefa,
        CURRENT_TIMESTAMP,
        'Criacao da tarefa',
        'Tarefa cadastrada no sistema.'
    );

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_registrar_historico
AFTER INSERT ON tarefas
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historico();


INSERT INTO colaboradores (nome, email, senha, ativo)
VALUES
('Pedro V', 'pv@empresa.com', 'pv123', TRUE),
('Bruna Costa', 'bruna@empresa.com', 'bruna123', TRUE),
('Pedro M', 'phmachadinho@empresa.com', 'phmachado123', TRUE);


INSERT INTO categorias (nome, descricao)
VALUES
('Planejamento', 'Organizacao das tarefas'),
('Desenvolvimento', 'Criacao e desenvolvimento de projetos'),
('Documentacao', 'Organizacao de documentos');


INSERT INTO tarefas
(id_colaborador, id_categoria, titulo, descricao,
 data_agendamento, prazo_entrega, status)
VALUES
(1, 1, 'Planejar projeto',
 'Definir as etapas do projeto',
 CURRENT_DATE, CURRENT_DATE + 3, 'Em andamento'),

(2, 2, 'Desenvolver sistema',
 'Criar a primeira versao do sistema',
 CURRENT_DATE, CURRENT_DATE + 7, 'Pendente'),

(3, 3, 'Documentar projeto',
 'Registrar as informacoes do projeto',
 CURRENT_DATE, CURRENT_DATE + 5, 'Concluída');


CREATE OR REPLACE FUNCTION fn_buscar_colaboradores(termo TEXT)
RETURNS TABLE (
    id_colaborador INTEGER,
    nome VARCHAR(100),
    email VARCHAR(150),
    ativo BOOLEAN
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        c.id_colaborador,
        c.nome,
        c.email,
        c.ativo
    FROM colaboradores c
    WHERE c.nome ILIKE '%' || termo || '%'
       OR c.email ILIKE '%' || termo || '%';
END;
$$;


CREATE OR REPLACE VIEW vw_painel_principal AS
SELECT
    c.nome AS nome_colaborador,
    t.titulo AS titulo_tarefa,
    cat.nome AS categoria,
    t.prazo_entrega,
    t.status
FROM tarefas t
INNER JOIN colaboradores c
    ON t.id_colaborador = c.id_colaborador
INNER JOIN categorias cat
    ON t.id_categoria = cat.id_categoria;


CREATE OR REPLACE VIEW vw_cronograma_prazos AS
SELECT
    t.id_tarefa,
    t.titulo AS titulo_tarefa,
    t.data_agendamento,
    t.prazo_entrega,
    t.status,
    (t.prazo_entrega - CURRENT_DATE) AS dias_restantes,
    c.nome AS nome_responsavel
FROM tarefas t
INNER JOIN colaboradores c
    ON t.id_colaborador = c.id_colaborador
ORDER BY t.prazo_entrega ASC;