--------------------------------------------------------------------------------
-- SISTEMA RH - DER
-- Consultas usadas nas regiões das páginas do APEX (referência, não é para executar)
-- Cada bloco indica a página e a região onde a consulta é colada no Page Designer.
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- Página 1 (Home) - região "Indicadores" (Cards)
-- Os links usam o caminho do app: ajuste /ords/r/<workspace>/<app>/ se exportar para outro lugar.
--------------------------------------------------------------------------------
SELECT valor, titulo, icone, link
  FROM (
        SELECT 1 AS ordem, COUNT(*) AS valor, 'Funcionários' AS titulo,
               'fa fa-users' AS icone,
               '/ords/r/projetosdeivid/sistema-rh-der/funcionários1?session=' || :APP_SESSION AS link
          FROM funcionarios
        UNION ALL
        SELECT 2, COUNT(*),
               'Férias em ' || INITCAP(TO_CHAR(ADD_MONTHS(SYSDATE, 1), 'FMMonth', 'NLS_DATE_LANGUAGE=PORTUGUESE')),
               'fa fa-calendar',
               '/ords/r/projetosdeivid/sistema-rh-der/férias?session=' || :APP_SESSION
          FROM vw_ferias_proximo_mes
        UNION ALL
        SELECT 3, COUNT(*), 'Ocorrências no mês',
               'fa fa-exclamation-triangle',
               '/ords/r/projetosdeivid/sistema-rh-der/ocorrências?session=' || :APP_SESSION
          FROM ocorrencias
         WHERE data_ocorrencia >= TRUNC(SYSDATE, 'MM')
       )
 ORDER BY ordem;

--------------------------------------------------------------------------------
-- Página 1 (Home) - item P1_MES_PROXIMO (computação Before Header)
-- Usado no título da região de férias: "Férias - &P1_MES_PROXIMO."
--------------------------------------------------------------------------------
SELECT INITCAP(TO_CHAR(ADD_MONTHS(SYSDATE, 1), 'FMMonth', 'NLS_DATE_LANGUAGE=PORTUGUESE')) FROM dual;

--------------------------------------------------------------------------------
-- Página 1 (Home) - região "Férias - Próximo mês" (Classic Report, Static ID ferias-60d)
-- A coluna PAGAMENTO desenha o botão Paga (verde) / Não paga (vermelho):
--   * ID_FERIAS e PAGA: Type = Hidden Column
--   * PAGAMENTO: Heading "Pagamento", Security > Escape special characters = Off
--------------------------------------------------------------------------------
SELECT id_ferias,
       funcionario,
       matricula,
       nome_cargo,
       data_inicio,
       data_fim,
       dias,
       situacao_label,
       paga,
       CASE paga
         WHEN 'S' THEN '<button type="button" class="btn-paga btn-paga--sim" data-id="' || id_ferias || '">Paga</button>'
         ELSE          '<button type="button" class="btn-paga btn-paga--nao" data-id="' || id_ferias || '">Não paga</button>'
       END AS pagamento
  FROM vw_ferias_proximo_mes

-- Página 1 - CSS > Inline (cores do botão):
--   .btn-paga { border: 0; border-radius: 999px; padding: 4px 14px; font-size: .8rem;
--               font-weight: 600; color: #fff; cursor: pointer; }
--   .btn-paga--nao { background: #C0392B; }   -- vermelho
--   .btn-paga--sim { background: #2E8B57; }   -- verde
--
-- Página 1 - item P1_ID_FERIAS: Hidden, Value Protected = Off (guarda a férias clicada)
--
-- Página 1 - Dynamic Action "Alternar pagamento"
--   When: Event Click, jQuery Selector .btn-paga, Event Scope Dynamic
--   True 1 - Set Value: JavaScript Expression this.triggeringElement.dataset.id -> P1_ID_FERIAS
--   True 2 - Execute Server-side Code (Items to Submit: P1_ID_FERIAS):
UPDATE ferias
   SET paga = CASE paga WHEN 'S' THEN 'N' ELSE 'S' END
 WHERE id_ferias = :P1_ID_FERIAS;
--   True 3 - Refresh: região "Férias - Próximo mês"

--------------------------------------------------------------------------------
-- Página 1 (Home) - região "Ocorrências" (Classic Report)
-- Mostra as ocorrências do mês atual e do mês anterior, mais as férias (não canceladas)
-- que tocaram o mês anterior. A janela anda sozinha: vira o mês, muda a lista.
--------------------------------------------------------------------------------
SELECT nome, descricao, data
  FROM (
        SELECT f.nome,
               'Ocorrência: ' || o.tipo_ocorrencia AS descricao,
               o.data_ocorrencia AS data
          FROM ocorrencias o
          JOIN funcionarios f ON f.id_funcionario = o.id_funcionario
         WHERE o.data_ocorrencia >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -1)
           AND o.data_ocorrencia <  ADD_MONTHS(TRUNC(SYSDATE, 'MM'), 1)
        UNION ALL
        SELECT f.nome,
               'Férias: ' || TO_CHAR(fr.data_inicio, 'DD/MM') || ' a '
                          || TO_CHAR(fr.data_fim, 'DD/MM') AS descricao,
               fr.data_inicio AS data
          FROM ferias fr
          JOIN funcionarios f ON f.id_funcionario = fr.id_funcionario
         WHERE fr.situacao <> 'CANCELADA'
           AND fr.data_inicio <  TRUNC(SYSDATE, 'MM')
           AND fr.data_fim    >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -1)
       )
 ORDER BY data DESC;

--------------------------------------------------------------------------------
-- Página 4 (Férias) - região do relatório (Interactive Report)
-- A coluna RECENTE alimenta o filtro padrão "Recente = Sim".
--------------------------------------------------------------------------------
SELECT fr.id_ferias,
       f.nome AS funcionario,
       f.matricula,
       fr.numero_processo,
       CASE fr.periodo
         WHEN 1 THEN '1º Período'
         WHEN 2 THEN '2º Período'
         WHEN 3 THEN '3º Período'
         WHEN 4 THEN '4º Período'
       END AS periodo,
       fr.data_inicio,
       fr.data_fim,
       fr.dias,
       fr.situacao,
       fr.observacao,
       CASE WHEN fr.data_fim >= TRUNC(SYSDATE, 'MM') THEN 'Sim' ELSE 'Não' END AS recente
  FROM ferias fr
  JOIN funcionarios f ON f.id_funcionario = fr.id_funcionario;

--------------------------------------------------------------------------------
-- Página 6 (Ocorrências) - região do relatório (Interactive Report)
-- A coluna RECENTE alimenta o filtro padrão "Recente = Sim": só o mês atual aparece
-- e a lista "limpa" sozinha na virada do mês (para ver as antigas, tire o filtro).
--------------------------------------------------------------------------------
SELECT o.id_ocorrencia,
       f.nome AS funcionario,
       f.matricula,
       o.numero_processo,
       o.data_ocorrencia,
       o.tipo_ocorrencia,
       o.descricao,
       o.registrado_por,
       CASE WHEN o.data_ocorrencia >= TRUNC(SYSDATE, 'MM') THEN 'Sim' ELSE 'Não' END AS recente
  FROM ocorrencias o
  JOIN funcionarios f ON f.id_funcionario = o.id_funcionario;

--------------------------------------------------------------------------------
-- Página 8 (Histórico - Funcionário) - lista de férias e ocorrências do funcionário
-- escolhido em P8_FUNCIONARIO, de 12 meses atrás até 12 meses à frente (Classic Report).
--------------------------------------------------------------------------------
SELECT data_evento,
       tipo,
       detalhe,
       processo,
       situacao
  FROM (
        SELECT fr.data_inicio AS data_evento,
               'Férias' AS tipo,
               'De ' || TO_CHAR(fr.data_inicio, 'DD/MM/YYYY') || ' a '
                     || TO_CHAR(fr.data_fim, 'DD/MM/YYYY')
                     || ' (' || fr.dias || ' dias)'
                     || CASE WHEN fr.observacao IS NOT NULL
                             THEN ' · ' || fr.observacao END AS detalhe,
               fr.numero_processo AS processo,
               INITCAP(REPLACE(fr.situacao, '_', ' ')) AS situacao
          FROM ferias fr
         WHERE fr.id_funcionario = :P8_FUNCIONARIO
           AND fr.data_fim    >= ADD_MONTHS(TRUNC(SYSDATE), -12)
           AND fr.data_inicio <= ADD_MONTHS(TRUNC(SYSDATE),  12)
        UNION ALL
        SELECT o.data_ocorrencia,
               CASE o.tipo_ocorrencia
                 WHEN 'ANOTACAO'    THEN 'Anotação'
                 WHEN 'ADVERTENCIA' THEN 'Advertência'
                 WHEN 'LICENCA'     THEN 'Licença'
                 ELSE INITCAP(o.tipo_ocorrencia)
               END,
               o.descricao,
               o.numero_processo,
               'Registrada'
          FROM ocorrencias o
         WHERE o.id_funcionario = :P8_FUNCIONARIO
           AND o.data_ocorrencia BETWEEN ADD_MONTHS(TRUNC(SYSDATE), -12)
                                     AND ADD_MONTHS(TRUNC(SYSDATE),  12)
       )
 ORDER BY data_evento DESC;

--------------------------------------------------------------------------------
-- Página 8 - item P8_FUNCIONARIO (Popup LOV) e página 5/7: busca de funcionário por nome
--------------------------------------------------------------------------------
SELECT nome || ' — Matrícula: ' || matricula AS d,
       id_funcionario AS r
  FROM funcionarios
 ORDER BY nome;
