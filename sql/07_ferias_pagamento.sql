--------------------------------------------------------------------------------
-- SISTEMA RH - DER
-- Script 07: Controle de pagamento das férias (botão Paga / Não paga na Home)
-- Rode depois do 06. Se for executar no SQL Commands do APEX, rode um comando por vez.
--------------------------------------------------------------------------------

-- S = férias paga, N = ainda não paga (as férias já cadastradas começam como N)
ALTER TABLE ferias ADD (
    paga CHAR(1) DEFAULT 'N' NOT NULL
         CONSTRAINT ck_ferias_paga CHECK (paga IN ('S', 'N'))
);

-- View da Home recriada com a coluna PAGA (mesma regra do script 05)
CREATE OR REPLACE VIEW vw_ferias_proximo_mes AS
SELECT fr.id_ferias,
       f.nome                              AS funcionario,
       f.matricula,
       c.nome_cargo,
       fr.data_inicio,
       fr.data_fim,
       fr.dias,
       TRUNC(fr.data_inicio) - TRUNC(SYSDATE) AS dias_para_iniciar,
       'Inicia em ' || (TRUNC(fr.data_inicio) - TRUNC(SYSDATE)) || ' dias' AS situacao_label,
       fr.paga
  FROM ferias fr
  JOIN funcionarios f ON f.id_funcionario = fr.id_funcionario
  JOIN cargos c        ON c.id_cargo = f.id_cargo
 WHERE fr.situacao = 'AGENDADA'
   AND fr.data_inicio >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1)
   AND fr.data_inicio <  ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 2);
