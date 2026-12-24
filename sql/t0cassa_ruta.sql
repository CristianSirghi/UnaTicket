-- UnaTicket: rutele pe care vinde un terminal SmartOne (schema GARA).
-- Se ruleaza o singura data pe fiecare baza, ca utilizatorul gara, INAINTE de a pune
-- pe server oracle_gara.php care citeste tabelul.
--
-- RUTA este ruta PRINCIPALA (T0RUTA.CODU cu CODUBAZA gol). Secundarele (T0RUTA.CODUBAZA =
-- ruta principala) nu se trec aici: PHP-ul le gaseste singur.
-- O casa poate avea una sau mai multe rute. Fara niciun rand, terminalul nu vinde.
-- Celelalte programe nu citesc tabelul, deci casele de la ghiseu nu sunt afectate.
-- Fara cheie straina spre T0RUTA: altfel nu s-ar mai putea sterge o ruta de aici.

CREATE TABLE T0CASSA_RUTA (
    CASA  VARCHAR2(5)  NOT NULL,
    RUTA  VARCHAR2(10) NOT NULL,
    CONSTRAINT T0CASSA_RUTA_PRIM PRIMARY KEY (CASA, RUTA),
    CONSTRAINT T0CASSA_RUTA_RCASA FOREIGN KEY (CASA) REFERENCES T0CASSA (COD)
);

COMMENT ON TABLE  T0CASSA_RUTA      IS 'UnaTicket: rutele pe care vinde casa unui terminal SmartOne';
COMMENT ON COLUMN T0CASSA_RUTA.CASA IS 'Casa terminalului (T0CASSA.COD)';
COMMENT ON COLUMN T0CASSA_RUTA.RUTA IS 'Ruta principala (T0RUTA.CODU); secundarele se iau dupa T0RUTA.CODUBAZA';

-- Legarea unei case de o ruta (exemplu):
--   INSERT INTO T0CASSA_RUTA (CASA, RUTA) VALUES ('97', '100788');
--   COMMIT;
