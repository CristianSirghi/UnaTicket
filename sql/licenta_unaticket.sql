-- UnaTicket in registrul de licente Unisim (schema LICENSES de pe cloudbd, PRODUCTIE).
-- Rulat pe 28.12.2026 cu test = 1: produsul UNATICKET, clientul GARILE_AUTO_TEST, licenta
-- GARILE_AUTO_TEST-UNATICKET-46. Pentru productie se ruleaza din nou, cu test = 0.
--
-- Clientul si licenta se adauga prin view-urile V_UNI_LIC_* (aceleasi ca in back-office): ele
-- verifica datele, fac singure codul clientului si scriu in LIC_ADMIN_LOG.
-- ID-urile NU se pun de mana: le ia baza din secvente. (Ghidul din UnaWaiter, cu MAX + 1 si
-- LIC_MOBILE_DEVICES, e dinainte de 15.12.2026: tabela de aparate este acum LIC_DEVICES.)
--
-- Se ruleaza INAINTE de a completa $gara_registry_client pe serverul PHP: fara licenta raspunsul
-- este NO_ACTIVE_LICENSE, iar cu $gara_registry_enforce = true aplicatia s-ar opri.

WHENEVER SQLERROR EXIT ROLLBACK

-- Clientul este firma garilor, nu aparatul (SMARTONE) si nu aplicatia (UNATICKET = produsul).
-- Codul fiscal e cel de pe bilete (TMS_SYSS.UM la gari, citit pe clouddev 28.12.2026).
-- is_test = 1: clientul GARILE_AUTO_TEST; pentru productie se ruleaza din nou cu 0: GARILE_AUTO.
DEFINE nume = 'Garile Auto'
DEFINE idno = '1006600030066'
DEFINE test = 1

-- Produsul, o singura data (view-ul de produse nu permite adaugarea).
INSERT INTO licenses.lic_products (product_code, product_name, platform, status, desktop_license_required, created_at)
SELECT 'UNATICKET', 'UnaTicket', 'MOBILE', 'ACTIVE', 0, SYSDATE FROM dual
WHERE NOT EXISTS (SELECT 1 FROM licenses.lic_products WHERE product_code = 'UNATICKET');

INSERT INTO licenses.v_uni_lic_clients (client_name, fiscal_code, is_test, status)
VALUES ('&nume', '&idno', &test, 'ACTIVE');

-- Fara device_limit si valid_to: aparatele doar se numara, fara limita si fara expirare.
INSERT INTO licenses.v_uni_lic_licenses (fiscal_code, is_test, product_code, license_status, license_type)
VALUES ('&idno', &test, 'UNATICKET', 'ACTIVE', 'DEVICE_LIMITED');

-- client_code de aici se pune in $gara_registry_client.
SELECT client_code, product_code, license_code, license_status
FROM licenses.v_uni_lic_licenses WHERE product_code = 'UNATICKET';

-- Daca randul de mai sus e corect: COMMIT;   altfel: ROLLBACK;
