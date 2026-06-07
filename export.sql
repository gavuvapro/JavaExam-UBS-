--
-- PostgreSQL database dump
--

\restrict rdnPlzkYFAqsWKKQ8u6zdUMTYV6y6bRnW4JCajmaavowuHzjaIi6zvLcy0hNcBN

-- Dumped from database version 17.10
-- Dumped by pg_dump version 17.10

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: 
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: generate_bill_notification(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.generate_bill_notification(p_bill_id uuid) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_customer_id UUID;
    v_full_names VARCHAR(255);
    v_billing_month INT;
    v_billing_year INT;
    v_total_amount DECIMAL(18,2);
    v_month_year TEXT;
    v_message TEXT;
BEGIN
    SELECT b.customer_id, c.full_names, b.billing_month, b.billing_year, b.total_amount
    INTO v_customer_id, v_full_names, v_billing_month, v_billing_year, v_total_amount
    FROM bills b
    JOIN customers c ON c.id = b.customer_id
    WHERE b.id = p_bill_id;

    IF v_customer_id IS NULL THEN
        RETURN;
    END IF;

    v_month_year := v_billing_month || '/' || v_billing_year;
    v_message := 'Dear ' || v_full_names || ', Your ' || v_month_year || ' utility bill of ' || v_total_amount || ' FRW has been successfully processed.';

    INSERT INTO notification_logs (customer_id, message, notification_type, sent)
    VALUES (v_customer_id, v_message, 'BILL_GENERATED', TRUE);
END;
$$;


ALTER FUNCTION public.generate_bill_notification(p_bill_id uuid) OWNER TO postgres;

--
-- Name: on_full_payment(uuid); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.on_full_payment(p_bill_id uuid) RETURNS void
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_customer_id UUID;
    v_full_names VARCHAR(255);
    v_bill_reference VARCHAR(50);
    v_message TEXT;
BEGIN
    SELECT b.customer_id, c.full_names, b.bill_reference
    INTO v_customer_id, v_full_names, v_bill_reference
    FROM bills b
    JOIN customers c ON c.id = b.customer_id
    WHERE b.id = p_bill_id;

    IF v_customer_id IS NULL THEN
        RETURN;
    END IF;

    UPDATE bills SET status = 'PAID' WHERE id = p_bill_id;

    v_message := 'Dear ' || v_full_names || ', Your payment for bill ' || v_bill_reference || ' has been received. Outstanding balance: 0 FRW.';

    INSERT INTO notification_logs (customer_id, message, notification_type, sent)
    VALUES (v_customer_id, v_message, 'PAYMENT_CONFIRMED', TRUE);
END;
$$;


ALTER FUNCTION public.on_full_payment(p_bill_id uuid) OWNER TO postgres;

--
-- Name: trg_after_bill_insert_func(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_after_bill_insert_func() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    PERFORM generate_bill_notification(NEW.id);
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.trg_after_bill_insert_func() OWNER TO postgres;

--
-- Name: trg_after_bill_update_payment_func(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.trg_after_bill_update_payment_func() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NEW.outstanding_balance = 0 AND OLD.outstanding_balance > 0 THEN
        PERFORM on_full_payment(NEW.id);
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.trg_after_bill_update_payment_func() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: app_user_roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.app_user_roles (
    app_user_id uuid NOT NULL,
    role_id uuid NOT NULL
);


ALTER TABLE public.app_user_roles OWNER TO postgres;

--
-- Name: app_users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.app_users (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    full_names character varying(255) NOT NULL,
    email character varying(255) NOT NULL,
    phone_number character varying(50),
    password character varying(255) NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.app_users OWNER TO postgres;

--
-- Name: bills; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.bills (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    bill_reference character varying(50) NOT NULL,
    customer_id uuid NOT NULL,
    meter_id uuid NOT NULL,
    meter_reading_id uuid,
    billing_month integer NOT NULL,
    billing_year integer NOT NULL,
    consumption numeric(18,2) NOT NULL,
    consumption_charge numeric(18,2) NOT NULL,
    service_charge numeric(18,2) DEFAULT 0 NOT NULL,
    tax_amount numeric(18,2) DEFAULT 0 NOT NULL,
    penalty_amount numeric(18,2) DEFAULT 0 NOT NULL,
    total_amount numeric(18,2) NOT NULL,
    amount_paid numeric(18,2) DEFAULT 0 NOT NULL,
    outstanding_balance numeric(18,2) NOT NULL,
    status character varying(20) DEFAULT 'PENDING'::character varying NOT NULL,
    generated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    approved_at timestamp without time zone,
    approved_by uuid,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.bills OWNER TO postgres;

--
-- Name: customers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.customers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    full_names character varying(255) NOT NULL,
    national_id character varying(50) NOT NULL,
    email character varying(255),
    phone_number character varying(50),
    address text,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    user_id uuid,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.customers OWNER TO postgres;

--
-- Name: flyway_schema_history; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.flyway_schema_history (
    installed_rank integer NOT NULL,
    version character varying(50),
    description character varying(200) NOT NULL,
    type character varying(20) NOT NULL,
    script character varying(1000) NOT NULL,
    checksum integer,
    installed_by character varying(100) NOT NULL,
    installed_on timestamp without time zone DEFAULT now() NOT NULL,
    execution_time integer NOT NULL,
    success boolean NOT NULL
);


ALTER TABLE public.flyway_schema_history OWNER TO postgres;

--
-- Name: meter_readings; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.meter_readings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    meter_id uuid NOT NULL,
    previous_reading numeric(18,2) DEFAULT 0 NOT NULL,
    current_reading numeric(18,2) NOT NULL,
    reading_date date NOT NULL,
    consumption numeric(18,2) NOT NULL,
    reading_month integer NOT NULL,
    reading_year integer NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.meter_readings OWNER TO postgres;

--
-- Name: meters; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.meters (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    meter_number character varying(100) NOT NULL,
    meter_type character varying(20) NOT NULL,
    installation_date date,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    customer_id uuid,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.meters OWNER TO postgres;

--
-- Name: notification_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.notification_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    customer_id uuid,
    message text NOT NULL,
    notification_type character varying(50) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    sent boolean DEFAULT false NOT NULL,
    email_recipient character varying(255),
    email_subject character varying(500),
    related_entity_id uuid,
    related_entity_type character varying(255)
);


ALTER TABLE public.notification_logs OWNER TO postgres;

--
-- Name: payments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.payments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    bill_id uuid NOT NULL,
    amount_paid numeric(18,2) NOT NULL,
    payment_method character varying(30) NOT NULL,
    payment_date date NOT NULL,
    reference character varying(100) NOT NULL,
    recorded_by uuid,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.payments OWNER TO postgres;

--
-- Name: penalty_configs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.penalty_configs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    penalty_type character varying(20) NOT NULL,
    value numeric(18,2) NOT NULL,
    grace_period_days integer DEFAULT 0 NOT NULL,
    effective_date date NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.penalty_configs OWNER TO postgres;

--
-- Name: roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.roles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(50) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.roles OWNER TO postgres;

--
-- Name: service_charges; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.service_charges (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name character varying(255) NOT NULL,
    amount numeric(18,2) NOT NULL,
    meter_type character varying(20) NOT NULL,
    effective_date date NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.service_charges OWNER TO postgres;

--
-- Name: tariff_tiers; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tariff_tiers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tariff_id uuid NOT NULL,
    min_units numeric(18,2) NOT NULL,
    max_units numeric(18,2),
    price_per_unit numeric(18,2) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.tariff_tiers OWNER TO postgres;

--
-- Name: tariffs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tariffs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    meter_type character varying(20) NOT NULL,
    tariff_type character varying(20) NOT NULL,
    unit_price numeric(18,2),
    effective_date date NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    description text,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.tariffs OWNER TO postgres;

--
-- Name: tax_configs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.tax_configs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tax_name character varying(100) NOT NULL,
    rate numeric(5,4) NOT NULL,
    effective_date date NOT NULL,
    status character varying(20) DEFAULT 'ACTIVE'::character varying NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL
);


ALTER TABLE public.tax_configs OWNER TO postgres;

--
-- Data for Name: app_user_roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.app_user_roles (app_user_id, role_id) FROM stdin;
d2619354-09cc-4ff9-a6de-26e90d28f1ed	c010c5c6-4558-4410-af65-8400de0aeb78
d2619354-09cc-4ff9-a6de-26e90d28f1ed	56004a65-0adb-4313-9776-2db05a1b91a1
d2619354-09cc-4ff9-a6de-26e90d28f1ed	84cb5589-72a8-4e6b-85c8-7ca651f13097
\.


--
-- Data for Name: app_users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.app_users (id, full_names, email, phone_number, password, status, created_at, updated_at) FROM stdin;
d2619354-09cc-4ff9-a6de-26e90d28f1ed	System Administrator	admin@wasac.rw	+250700000001	$2a$10$KqOy2MaRSXuGHeYBee522ebjLr3Ah/9ttiKTH5EgI0WQSaXUzSHlK	ACTIVE	2026-06-07 14:41:17.686077	2026-06-07 14:41:17.686077
\.


--
-- Data for Name: bills; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.bills (id, bill_reference, customer_id, meter_id, meter_reading_id, billing_month, billing_year, consumption, consumption_charge, service_charge, tax_amount, penalty_amount, total_amount, amount_paid, outstanding_balance, status, generated_at, approved_at, approved_by, created_at, updated_at) FROM stdin;
346a3cb9-86fe-4b32-a5e9-613fa5e0dac6	BILL-94EBE7A8	f503dc55-f157-49b5-adec-cb8c28e30799	d16ad375-2c28-4583-9fe2-61975a6d7929	071e01c2-c892-40c0-943f-a3d3f3fca5fb	5	2026	220.50	77175.00	500.00	13981.50	0.00	91656.50	91656.50	0.00	PAID	2026-06-07 14:54:54.008957	\N	\N	2026-06-07 14:54:54.012958	2026-06-07 14:58:07.545336
610ed4d6-6c7d-41e6-b580-4cfed1d28bf2	BILL-92BAF494	8156abdf-cbe4-4743-8625-594a18d899e1	6f3e87ed-dc62-4d23-b047-9ceb4e346771	7584c6a1-5b22-4d91-9d03-471b51c42e13	5	2026	220.50	77175.00	500.00	13981.50	0.00	91656.50	91656.50	0.00	PAID	2026-06-07 15:13:15.719508	\N	\N	2026-06-07 15:13:15.720429	2026-06-07 15:13:46.604751
\.


--
-- Data for Name: customers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.customers (id, full_names, national_id, email, phone_number, address, status, user_id, created_at, updated_at) FROM stdin;
f503dc55-f157-49b5-adec-cb8c28e30799	Ingabo Fabrice	119907008765432	ingabo1234@gmail.com	+250788111222	KK 321 Ave, Kigali, Rwanda	ACTIVE	\N	2026-06-07 14:49:21.889467	2026-06-07 14:49:21.889467
8156abdf-cbe4-4743-8625-594a18d899e1	Ingabo Fabrice	119907008765439	uwamahorobonaventure@gmail.com	+250788111222	KK 321 Ave, Kigali, Rwanda	ACTIVE	\N	2026-06-07 15:11:19.527485	2026-06-07 15:11:19.527485
\.


--
-- Data for Name: flyway_schema_history; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.flyway_schema_history (installed_rank, version, description, type, script, checksum, installed_by, installed_on, execution_time, success) FROM stdin;
1	1	init schema	SQL	V1__init_schema.sql	694479887	postgres	2026-06-07 14:41:10.846342	111	t
2	2	create routines	SQL	V2__create_routines.sql	331042626	postgres	2026-06-07 14:41:10.979562	12	t
3	3	add audit columns to roles	SQL	V3__add_audit_columns_to_roles.sql	-1542859279	postgres	2026-06-07 14:41:11.002316	4	t
4	4	add notification email columns	SQL	V4__add_notification_email_columns.sql	1229831649	postgres	2026-06-07 14:41:11.012694	1	t
5	5	add related entity columns to notification logs	SQL	V5__add_related_entity_columns_to_notification_logs.sql	-349244918	postgres	2026-06-07 14:46:20.861451	5	t
6	6	make notification logs customer id nullable	SQL	V6__make_notification_logs_customer_id_nullable.sql	1474470085	postgres	2026-06-07 14:47:59.433397	4	t
\.


--
-- Data for Name: meter_readings; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.meter_readings (id, meter_id, previous_reading, current_reading, reading_date, consumption, reading_month, reading_year, created_at, updated_at) FROM stdin;
071e01c2-c892-40c0-943f-a3d3f3fca5fb	d16ad375-2c28-4583-9fe2-61975a6d7929	500.00	720.50	2026-05-31	220.50	5	2026	2026-06-07 14:51:53.753058	2026-06-07 14:51:53.753058
7584c6a1-5b22-4d91-9d03-471b51c42e13	6f3e87ed-dc62-4d23-b047-9ceb4e346771	500.00	720.50	2026-05-31	220.50	5	2026	2026-06-07 15:12:21.027926	2026-06-07 15:12:21.027926
\.


--
-- Data for Name: meters; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.meters (id, meter_number, meter_type, installation_date, status, customer_id, created_at, updated_at) FROM stdin;
d16ad375-2c28-4583-9fe2-61975a6d7929	WTR-2026-002	WATER	2026-01-20	ACTIVE	f503dc55-f157-49b5-adec-cb8c28e30799	2026-06-07 14:51:14.599846	2026-06-07 14:51:14.599846
6f3e87ed-dc62-4d23-b047-9ceb4e346771	WTR-2026-023	WATER	2026-01-20	ACTIVE	8156abdf-cbe4-4743-8625-594a18d899e1	2026-06-07 15:11:53.040315	2026-06-07 15:11:53.040315
\.


--
-- Data for Name: notification_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.notification_logs (id, customer_id, message, notification_type, created_at, sent, email_recipient, email_subject, related_entity_id, related_entity_type) FROM stdin;
e7db6c1b-cac2-4ea9-aed6-a85d1bd91f1f	\N	User 'System Administrator' (admin@wasac.rw) logged in at 2026-06-07 14:48:10.	USER_LOGGED_IN	2026-06-07 14:48:10.734891	t	\N	\N	d2619354-09cc-4ff9-a6de-26e90d28f1ed	AppUser
59482ef4-b1eb-456e-a480-01bf80fc9128	f503dc55-f157-49b5-adec-cb8c28e30799	Customer 'Ingabo Fabrice' (National ID: 119907008765432) was registered successfully.	CUSTOMER_CREATED	2026-06-07 14:49:21.904352	t	\N	\N	f503dc55-f157-49b5-adec-cb8c28e30799	Customer
880bd5fe-3e42-4e8a-bd97-bc3a0fccabee	f503dc55-f157-49b5-adec-cb8c28e30799	Meter 'WTR-2026-002' (WATER) was registered for customer 'Ingabo Fabrice'.	METER_CREATED	2026-06-07 14:51:14.602846	t	\N	\N	d16ad375-2c28-4583-9fe2-61975a6d7929	Meter
b564a4e9-a28a-4ba9-9059-449e5b77e183	f503dc55-f157-49b5-adec-cb8c28e30799	Reading captured for meter 'WTR-2026-002' (5/2026): consumption = 220.50 units.	READING_CAPTURED	2026-06-07 14:51:53.757984	t	\N	\N	071e01c2-c892-40c0-943f-a3d3f3fca5fb	MeterReading
664d53e4-8d32-406d-be72-3ffda28c722f	\N	Tariff created: WATER FLAT (v1) starting 2026-01-01.	TARIFF_CREATED	2026-06-07 14:52:49.11883	t	\N	\N	e90821b2-737c-40f0-8d9e-a129cdf02499	Tariff
77bcb8a7-1e75-44ef-8bcc-34f8734282e0	\N	Tariff 'Water flat rate 2026' (v1) activated for WATER. Previous active tariff deactivated.	TARIFF_ACTIVATED	2026-06-07 14:53:26.071393	t	\N	\N	e90821b2-737c-40f0-8d9e-a129cdf02499	Tariff
871d3d79-af9c-4b14-b931-770bd2aab0bc	\N	Service charge created: 'Monthly Maintenance Fee' = 500.00 FRW for WATER.	SERVICE_CHARGE_CREATED	2026-06-07 14:54:10.577861	t	\N	\N	8adbb771-e363-4800-a9a1-4b1ce47636da	ServiceCharge
f0f84ea2-e3ce-4643-9fae-9cead4d5700a	\N	Tax config created: 'VAT' = 18.00% effective 2026-01-01.	TAX_CONFIG_CREATED	2026-06-07 14:54:45.979516	t	\N	\N	12005325-8fdb-41da-9ba4-3f1f1c3f0f20	TaxConfig
c371e410-2684-4fa3-bc40-f8c81caa63a0	f503dc55-f157-49b5-adec-cb8c28e30799	Dear Ingabo Fabrice, Your 5/2026 utility bill of 91656.50 FRW has been successfully processed.	BILL_GENERATED	2026-06-07 14:54:53.989708	t	\N	\N	\N	\N
d7a2486b-0c2a-4be6-ae84-4ae22c865ece	f503dc55-f157-49b5-adec-cb8c28e30799	Payment of 91656.5 FRW recorded for bill 'BILL-94EBE7A8' via BANK_TRANSFER. Outstanding balance: 0.00 FRW.	PAYMENT_RECORDED	2026-06-07 14:58:06.747791	t	\N	\N	953861b5-a698-437a-99b4-29bc3f262ddd	Payment
8cb675c6-44a3-4c1a-8e5b-83d7b7580d23	f503dc55-f157-49b5-adec-cb8c28e30799	Dear Ingabo Fabrice, Your payment for bill BILL-94EBE7A8 has been received. Outstanding balance: 0 FRW.	PAYMENT_CONFIRMED	2026-06-07 14:58:06.735433	t	\N	\N	\N	\N
0657377e-e742-4042-95d3-6f65cb2b7c15	f503dc55-f157-49b5-adec-cb8c28e30799	Dear Ingabo Fabrice, Your payment for bill 'BILL-94EBE7A8' has been received. Outstanding balance: 0 FRW.	PAYMENT_CONFIRMED	2026-06-07 14:58:06.749752	t	ingabo1234@gmail.com	Payment Confirmation - BILL-94EBE7A8	953861b5-a698-437a-99b4-29bc3f262ddd	Payment
d1347ed6-a625-42da-8f79-e2f2070ac490	\N	User 'System Administrator' (admin@wasac.rw) logged in at 2026-06-07 15:09:41.	USER_LOGGED_IN	2026-06-07 15:09:41.949345	t	\N	\N	d2619354-09cc-4ff9-a6de-26e90d28f1ed	AppUser
62814ce8-6294-4c25-bdae-10e16a1b31e8	8156abdf-cbe4-4743-8625-594a18d899e1	Customer 'Ingabo Fabrice' (National ID: 119907008765439) was registered successfully.	CUSTOMER_CREATED	2026-06-07 15:11:19.527485	t	\N	\N	8156abdf-cbe4-4743-8625-594a18d899e1	Customer
7587f430-b16e-4580-b7f0-d13099cb776c	8156abdf-cbe4-4743-8625-594a18d899e1	Meter 'WTR-2026-023' (WATER) was registered for customer 'Ingabo Fabrice'.	METER_CREATED	2026-06-07 15:11:53.040315	t	\N	\N	6f3e87ed-dc62-4d23-b047-9ceb4e346771	Meter
f72a9d64-6819-4316-83de-a9a842620f22	8156abdf-cbe4-4743-8625-594a18d899e1	Reading captured for meter 'WTR-2026-023' (5/2026): consumption = 220.50 units.	READING_CAPTURED	2026-06-07 15:12:21.027926	t	\N	\N	7584c6a1-5b22-4d91-9d03-471b51c42e13	MeterReading
a2bcd55c-cbb4-4c1e-8c85-803a9360d685	8156abdf-cbe4-4743-8625-594a18d899e1	Dear Ingabo Fabrice, Your 5/2026 utility bill of 91656.50 FRW has been successfully processed.	BILL_GENERATED	2026-06-07 15:13:15.694874	t	\N	\N	\N	\N
0e876c6e-6075-45bc-806e-f62cbd88ec10	8156abdf-cbe4-4743-8625-594a18d899e1	Payment of 91656.5 FRW recorded for bill 'BILL-92BAF494' via BANK_TRANSFER. Outstanding balance: 0.00 FRW.	PAYMENT_RECORDED	2026-06-07 15:13:44.993492	t	\N	\N	f20b4fbc-bfda-4068-bad5-bde0926dc8a0	Payment
7fb14d01-c97f-41e0-9fb7-ebc17ac599c5	8156abdf-cbe4-4743-8625-594a18d899e1	Dear Ingabo Fabrice, Your payment for bill BILL-92BAF494 has been received. Outstanding balance: 0 FRW.	PAYMENT_CONFIRMED	2026-06-07 15:13:44.988286	t	\N	\N	\N	\N
2139ab72-64f3-49d4-a385-c6df26d0c7eb	8156abdf-cbe4-4743-8625-594a18d899e1	Dear Ingabo Fabrice, Your payment for bill 'BILL-92BAF494' has been received. Outstanding balance: 0 FRW.	PAYMENT_CONFIRMED	2026-06-07 15:13:44.994489	t	uwamahorobonaventure@gmail.com	Payment Confirmation - BILL-92BAF494	f20b4fbc-bfda-4068-bad5-bde0926dc8a0	Payment
\.


--
-- Data for Name: payments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.payments (id, bill_id, amount_paid, payment_method, payment_date, reference, recorded_by, created_at, updated_at) FROM stdin;
953861b5-a698-437a-99b4-29bc3f262ddd	346a3cb9-86fe-4b32-a5e9-613fa5e0dac6	91656.50	BANK_TRANSFER	2026-06-15	PAY-0B3E1B19	d2619354-09cc-4ff9-a6de-26e90d28f1ed	2026-06-07 14:58:06.742754	2026-06-07 14:58:06.742754
f20b4fbc-bfda-4068-bad5-bde0926dc8a0	610ed4d6-6c7d-41e6-b580-4cfed1d28bf2	91656.50	BANK_TRANSFER	2026-06-15	PAY-7DD5FCDF	d2619354-09cc-4ff9-a6de-26e90d28f1ed	2026-06-07 15:13:44.993492	2026-06-07 15:13:44.993492
\.


--
-- Data for Name: penalty_configs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.penalty_configs (id, penalty_type, value, grace_period_days, effective_date, status, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.roles (id, name, created_at, updated_at) FROM stdin;
84cb5589-72a8-4e6b-85c8-7ca651f13097	ROLE_ADMIN	2026-06-07 14:41:17.49528	2026-06-07 14:41:17.49528
c010c5c6-4558-4410-af65-8400de0aeb78	ROLE_OPERATOR	2026-06-07 14:41:17.558306	2026-06-07 14:41:17.558306
56004a65-0adb-4313-9776-2db05a1b91a1	ROLE_FINANCE	2026-06-07 14:41:17.564078	2026-06-07 14:41:17.564078
992a4669-434a-48e4-ae01-7033ddc1bf96	ROLE_CUSTOMER	2026-06-07 14:41:17.570079	2026-06-07 14:41:17.570079
\.


--
-- Data for Name: service_charges; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.service_charges (id, name, amount, meter_type, effective_date, status, created_at, updated_at) FROM stdin;
8adbb771-e363-4800-a9a1-4b1ce47636da	Monthly Maintenance Fee	500.00	WATER	2026-01-01	ACTIVE	2026-06-07 14:54:10.57596	2026-06-07 14:54:10.57596
\.


--
-- Data for Name: tariff_tiers; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.tariff_tiers (id, tariff_id, min_units, max_units, price_per_unit, created_at, updated_at) FROM stdin;
\.


--
-- Data for Name: tariffs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.tariffs (id, meter_type, tariff_type, unit_price, effective_date, version, status, description, created_at, updated_at) FROM stdin;
e90821b2-737c-40f0-8d9e-a129cdf02499	WATER	FLAT	350.00	2026-01-01	1	ACTIVE	Water flat rate 2026	2026-06-07 14:52:49.115593	2026-06-07 14:53:26.077391
\.


--
-- Data for Name: tax_configs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.tax_configs (id, tax_name, rate, effective_date, status, created_at, updated_at) FROM stdin;
12005325-8fdb-41da-9ba4-3f1f1c3f0f20	VAT	0.1800	2026-01-01	ACTIVE	2026-06-07 14:54:45.97551	2026-06-07 14:54:45.97551
\.


--
-- Name: app_user_roles app_user_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.app_user_roles
    ADD CONSTRAINT app_user_roles_pkey PRIMARY KEY (app_user_id, role_id);


--
-- Name: app_users app_users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.app_users
    ADD CONSTRAINT app_users_email_key UNIQUE (email);


--
-- Name: app_users app_users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.app_users
    ADD CONSTRAINT app_users_pkey PRIMARY KEY (id);


--
-- Name: bills bills_bill_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_bill_reference_key UNIQUE (bill_reference);


--
-- Name: bills bills_meter_reading_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_meter_reading_id_key UNIQUE (meter_reading_id);


--
-- Name: bills bills_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_pkey PRIMARY KEY (id);


--
-- Name: customers customers_national_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_national_id_key UNIQUE (national_id);


--
-- Name: customers customers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_pkey PRIMARY KEY (id);


--
-- Name: customers customers_user_id_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_user_id_key UNIQUE (user_id);


--
-- Name: flyway_schema_history flyway_schema_history_pk; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.flyway_schema_history
    ADD CONSTRAINT flyway_schema_history_pk PRIMARY KEY (installed_rank);


--
-- Name: meter_readings meter_readings_meter_id_reading_month_reading_year_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.meter_readings
    ADD CONSTRAINT meter_readings_meter_id_reading_month_reading_year_key UNIQUE (meter_id, reading_month, reading_year);


--
-- Name: meter_readings meter_readings_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.meter_readings
    ADD CONSTRAINT meter_readings_pkey PRIMARY KEY (id);


--
-- Name: meters meters_meter_number_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.meters
    ADD CONSTRAINT meters_meter_number_key UNIQUE (meter_number);


--
-- Name: meters meters_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.meters
    ADD CONSTRAINT meters_pkey PRIMARY KEY (id);


--
-- Name: notification_logs notification_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notification_logs
    ADD CONSTRAINT notification_logs_pkey PRIMARY KEY (id);


--
-- Name: payments payments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);


--
-- Name: payments payments_reference_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_reference_key UNIQUE (reference);


--
-- Name: penalty_configs penalty_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.penalty_configs
    ADD CONSTRAINT penalty_configs_pkey PRIMARY KEY (id);


--
-- Name: roles roles_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_name_key UNIQUE (name);


--
-- Name: roles roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);


--
-- Name: service_charges service_charges_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.service_charges
    ADD CONSTRAINT service_charges_pkey PRIMARY KEY (id);


--
-- Name: tariff_tiers tariff_tiers_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tariff_tiers
    ADD CONSTRAINT tariff_tiers_pkey PRIMARY KEY (id);


--
-- Name: tariffs tariffs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tariffs
    ADD CONSTRAINT tariffs_pkey PRIMARY KEY (id);


--
-- Name: tax_configs tax_configs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tax_configs
    ADD CONSTRAINT tax_configs_pkey PRIMARY KEY (id);


--
-- Name: flyway_schema_history_s_idx; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX flyway_schema_history_s_idx ON public.flyway_schema_history USING btree (success);


--
-- Name: idx_bills_customer; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bills_customer ON public.bills USING btree (customer_id);


--
-- Name: idx_bills_reference; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bills_reference ON public.bills USING btree (bill_reference);


--
-- Name: idx_bills_status; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_bills_status ON public.bills USING btree (status);


--
-- Name: idx_customers_national_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_customers_national_id ON public.customers USING btree (national_id);


--
-- Name: idx_customers_user; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_customers_user ON public.customers USING btree (user_id);


--
-- Name: idx_meter_readings_meter; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_meter_readings_meter ON public.meter_readings USING btree (meter_id);


--
-- Name: idx_meters_customer; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_meters_customer ON public.meters USING btree (customer_id);


--
-- Name: idx_meters_number; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_meters_number ON public.meters USING btree (meter_number);


--
-- Name: idx_notification_logs_customer; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_notification_logs_customer ON public.notification_logs USING btree (customer_id);


--
-- Name: idx_payments_bill; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_payments_bill ON public.payments USING btree (bill_id);


--
-- Name: bills trg_after_bill_insert; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_after_bill_insert AFTER INSERT ON public.bills FOR EACH ROW EXECUTE FUNCTION public.trg_after_bill_insert_func();


--
-- Name: bills trg_after_payment_update; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_after_payment_update AFTER UPDATE ON public.bills FOR EACH ROW EXECUTE FUNCTION public.trg_after_bill_update_payment_func();


--
-- Name: app_user_roles app_user_roles_app_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.app_user_roles
    ADD CONSTRAINT app_user_roles_app_user_id_fkey FOREIGN KEY (app_user_id) REFERENCES public.app_users(id) ON DELETE CASCADE;


--
-- Name: app_user_roles app_user_roles_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.app_user_roles
    ADD CONSTRAINT app_user_roles_role_id_fkey FOREIGN KEY (role_id) REFERENCES public.roles(id) ON DELETE CASCADE;


--
-- Name: bills bills_approved_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.app_users(id) ON DELETE SET NULL;


--
-- Name: bills bills_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;


--
-- Name: bills bills_meter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_meter_id_fkey FOREIGN KEY (meter_id) REFERENCES public.meters(id) ON DELETE CASCADE;


--
-- Name: bills bills_meter_reading_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.bills
    ADD CONSTRAINT bills_meter_reading_id_fkey FOREIGN KEY (meter_reading_id) REFERENCES public.meter_readings(id) ON DELETE SET NULL;


--
-- Name: customers customers_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.customers
    ADD CONSTRAINT customers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.app_users(id) ON DELETE SET NULL;


--
-- Name: meter_readings meter_readings_meter_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.meter_readings
    ADD CONSTRAINT meter_readings_meter_id_fkey FOREIGN KEY (meter_id) REFERENCES public.meters(id) ON DELETE CASCADE;


--
-- Name: meters meters_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.meters
    ADD CONSTRAINT meters_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE SET NULL;


--
-- Name: notification_logs notification_logs_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.notification_logs
    ADD CONSTRAINT notification_logs_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;


--
-- Name: payments payments_bill_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_bill_id_fkey FOREIGN KEY (bill_id) REFERENCES public.bills(id) ON DELETE CASCADE;


--
-- Name: payments payments_recorded_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES public.app_users(id) ON DELETE SET NULL;


--
-- Name: tariff_tiers tariff_tiers_tariff_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.tariff_tiers
    ADD CONSTRAINT tariff_tiers_tariff_id_fkey FOREIGN KEY (tariff_id) REFERENCES public.tariffs(id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict rdnPlzkYFAqsWKKQ8u6zdUMTYV6y6bRnW4JCajmaavowuHzjaIi6zvLcy0hNcBN

