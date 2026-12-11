-- ════════════════════════════════════════════════════════════════════
--  Baywatch Service OS — database schema for Supabase (PostgreSQL 15+)
--
--  HOW TO RUN: Supabase → SQL Editor → New query → paste this whole file → Run.
--  Run it ONCE on a new, empty project. Everything runs in one transaction: if
--  anything fails (e.g. run a second time → "already exists"), nothing changes.
--
--  What it creates: all 38 tables, enum types, keys, indexes and foreign keys
--  the backend uses — generated from the backend's own models (create_all +
--  ensure_*_schema), so it matches the code exactly. Then it locks the tables
--  away from Supabase's public Data API (see SECURITY at the end).
--
--  It contains NO data. Either:
--    • fresh start — the backend's first boot creates branches, bays and logins
--      (render.yaml: SEED_ON_STARTUP=true + generated SEED_*_PASSWORD), or
--    • move existing data — load your exported data file with psql afterwards
--      (docs/deployment/DEPLOY_GUIDE.md, "Moving your existing data").
--
--  Regenerate after model changes: boot the backend on an empty Postgres and
--  pg_dump --schema-only --no-owner --no-privileges --schema=public.
-- ════════════════════════════════════════════════════════════════════

BEGIN;

-- type: leavestatus

CREATE TYPE public.leavestatus AS ENUM (
    'pending',
    'approved',
    'rejected'
);

-- type: priority

CREATE TYPE public.priority AS ENUM (
    'high',
    'medium',
    'low'
);

-- type: queuestatus

CREATE TYPE public.queuestatus AS ENUM (
    'queued',
    'assigned',
    'active',
    'completed'
);

-- type: recordingstatus

CREATE TYPE public.recordingstatus AS ENUM (
    'idle',
    'recording',
    'active',
    'expiring',
    'expired'
);

-- type: sessionstatus

CREATE TYPE public.sessionstatus AS ENUM (
    'assigned',
    'running',
    'paused',
    'completed'
);

-- type: testdrivestatus

CREATE TYPE public.testdrivestatus AS ENUM (
    'assigned',
    'running',
    'completed',
    'cancelled',
    'failed'
);

-- type: userrole

CREATE TYPE public.userrole AS ENUM (
    'master_admin',
    'admin',
    'worker'
);

-- type: watchdecision

CREATE TYPE public.watchdecision AS ENUM (
    'sent',
    'not_sent'
);

-- type: watchstatus

CREATE TYPE public.watchstatus AS ENUM (
    'created',
    'live',
    'paused',
    'completed',
    'expired',
    'not_sent',
    'eligible'
);

-- table: audit_logs

CREATE TABLE public.audit_logs (
    id character varying(36) NOT NULL,
    action character varying NOT NULL,
    entity_type character varying,
    entity_id character varying,
    changed_by character varying(36),
    old_value json,
    new_value json,
    "timestamp" timestamp without time zone NOT NULL
);

-- table: barricade_bill_approvals

CREATE TABLE public.barricade_bill_approvals (
    id character varying(36) NOT NULL,
    branch_id character varying,
    bill_no character varying(40),
    job_card_id character varying(36),
    vehicle_number_raw character varying,
    vehicle_number_normalized character varying(32),
    customer_name character varying,
    amount double precision,
    payment_status character varying(12) NOT NULL,
    bill_pdf_path character varying(512),
    extracted_json text,
    uploaded_by_admin_id character varying,
    uploaded_by_admin_name character varying,
    uploaded_at timestamp without time zone,
    status character varying(12) NOT NULL,
    notes text,
    used_event_id character varying(36),
    used_at timestamp without time zone,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: barricade_camera_configs

CREATE TABLE public.barricade_camera_configs (
    id character varying(36) NOT NULL,
    branch_id character varying,
    direction character varying(8) NOT NULL,
    camera_name character varying,
    brand character varying,
    ip_address character varying,
    rtsp_port integer,
    rtsp_path character varying,
    username_encrypted text,
    password_encrypted text,
    enabled boolean NOT NULL,
    detection_enabled boolean NOT NULL,
    roi_json text,
    detection_threshold double precision NOT NULL,
    ocr_threshold double precision NOT NULL,
    frame_sample_fps double precision NOT NULL,
    cooldown_seconds integer NOT NULL,
    auto_open_known_vehicle boolean NOT NULL,
    auto_open_person boolean NOT NULL,
    require_admin_unknown boolean NOT NULL,
    last_seen_at timestamp without time zone,
    last_error text,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: barricade_controller_configs

CREATE TABLE public.barricade_controller_configs (
    id character varying(36) NOT NULL,
    branch_id character varying,
    controller_type character varying(16) NOT NULL,
    entrance_open_command text,
    exit_open_command text,
    http_method character varying(8),
    status_endpoint character varying,
    mqtt_topic character varying,
    cooldown_seconds integer NOT NULL,
    max_open_seconds integer NOT NULL,
    enabled boolean NOT NULL,
    last_command_at timestamp without time zone,
    last_status character varying,
    last_error text,
    updated_at timestamp without time zone,
    controller_online boolean NOT NULL,
    barrier_state character varying(12),
    beam_status character varying(12),
    loop_status character varying(12),
    manual_override_active boolean NOT NULL,
    power_status character varying(12),
    network_status character varying(12),
    fault_reason text,
    require_safety_status_for_open boolean NOT NULL,
    last_safety_at timestamp without time zone,
    last_safety_error text,
    safety_status_json text,
    created_at timestamp without time zone NOT NULL
);

-- table: barricade_decision_logs

CREATE TABLE public.barricade_decision_logs (
    id character varying(36) NOT NULL,
    event_id character varying(36),
    actor_type character varying(12),
    actor_id character varying,
    actor_name character varying,
    action character varying(40),
    reason text,
    metadata_json text,
    created_at timestamp without time zone NOT NULL
);

-- table: barricade_events

CREATE TABLE public.barricade_events (
    id character varying(36) NOT NULL,
    event_no character varying(24) NOT NULL,
    branch_id character varying,
    direction character varying(8) NOT NULL,
    camera_config_id character varying(36),
    object_type character varying(12) NOT NULL,
    detection_confidence double precision,
    vehicle_number_raw character varying,
    vehicle_number_normalized character varying(32),
    ocr_confidence double precision,
    event_time timestamp without time zone NOT NULL,
    entry_time timestamp without time zone,
    exit_time timestamp without time zone,
    status character varying(16) NOT NULL,
    decision_reason text,
    linked_job_card_id character varying(36),
    linked_intake_id character varying(36),
    linked_test_drive_id character varying(36),
    linked_bill_id character varying(36),
    approved_by_admin_id character varying,
    approved_by_admin_name character varying,
    approved_at timestamp without time zone,
    authorization_source character varying(20),
    barrier_opened_at timestamp without time zone,
    relay_result_json text,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: barricade_media

CREATE TABLE public.barricade_media (
    id character varying(36) NOT NULL,
    event_id character varying(36) NOT NULL,
    branch_id character varying,
    media_type character varying(16) NOT NULL,
    file_path character varying(512),
    mime_type character varying,
    size_bytes integer,
    status character varying(16) NOT NULL,
    expires_at timestamp without time zone,
    deleted_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: barricade_temporary_approvals

CREATE TABLE public.barricade_temporary_approvals (
    id character varying(36) NOT NULL,
    branch_id character varying,
    approval_type character varying(16) NOT NULL,
    vehicle_number_normalized character varying(32),
    object_type character varying(12),
    linked_test_drive_id character varying(36),
    linked_worker_id character varying(36),
    linked_job_card_id character varying(36),
    valid_from timestamp without time zone,
    valid_until timestamp without time zone,
    status character varying(12) NOT NULL,
    notes text,
    created_by_admin_id character varying,
    created_by_admin_name character varying,
    used_event_id character varying(36),
    used_at timestamp without time zone,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: bay_cameras

CREATE TABLE public.bay_cameras (
    id character varying(36) NOT NULL,
    bay_id character varying(36) NOT NULL,
    camera_id character varying(40) NOT NULL,
    name character varying,
    brand character varying,
    ip_address character varying,
    rtsp_url character varying,
    rtsp_port integer NOT NULL,
    rtsp_path character varying,
    onvif_port integer NOT NULL,
    username character varying,
    password character varying,
    enabled boolean NOT NULL,
    last_seen timestamp without time zone,
    last_error character varying,
    created_at timestamp without time zone
);

-- table: bay_temp_assignments

CREATE TABLE public.bay_temp_assignments (
    id character varying(36) NOT NULL,
    bay_id character varying(36) NOT NULL,
    replacement_worker_id character varying(36) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    reason character varying NOT NULL
);

-- table: bays

CREATE TABLE public.bays (
    id character varying(36) NOT NULL,
    bay_number integer NOT NULL,
    name character varying,
    description character varying,
    camera_channel character varying,
    branch_id character varying NOT NULL,
    primary_worker_id character varying(36),
    status character varying NOT NULL,
    is_active boolean NOT NULL
);

-- table: branches

CREATE TABLE public.branches (
    id character varying NOT NULL,
    name character varying NOT NULL,
    location character varying NOT NULL,
    status character varying NOT NULL
);

-- table: camera_sessions

CREATE TABLE public.camera_sessions (
    id character varying(20) NOT NULL,
    service_session_id character varying(20) NOT NULL,
    bay_id character varying(36) NOT NULL,
    started_at timestamp without time zone,
    stopped_at timestamp without time zone,
    status character varying NOT NULL
);

-- table: customer_approval_audit_events

CREATE TABLE public.customer_approval_audit_events (
    id character varying(36) NOT NULL,
    approval_request_id character varying(20) NOT NULL,
    actor_type character varying(16) NOT NULL,
    actor_name character varying,
    version_no integer,
    event_type character varying(32) NOT NULL,
    message text,
    metadata_json text,
    created_at timestamp without time zone NOT NULL
);

-- table: customer_approval_items

CREATE TABLE public.customer_approval_items (
    id character varying(36) NOT NULL,
    approval_request_id character varying(20) NOT NULL,
    source character varying(20) NOT NULL,
    reason_type character varying(12) NOT NULL,
    item_name character varying NOT NULL,
    product_code character varying,
    quantity double precision NOT NULL,
    unit_price double precision NOT NULL,
    estimated_minutes integer NOT NULL,
    amount double precision NOT NULL,
    unit_value double precision,
    service_cost double precision,
    labour_cost double precision,
    total_cost double precision,
    has_missing_cost boolean NOT NULL,
    description text,
    admin_note text,
    customer_status character varying(12) NOT NULL,
    final_included boolean NOT NULL,
    sort_order integer NOT NULL,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: customer_approval_links

CREATE TABLE public.customer_approval_links (
    id character varying(36) NOT NULL,
    approval_request_id character varying(20) NOT NULL,
    version_no integer NOT NULL,
    token_hash character varying(64),
    token_last4 character varying(8),
    status character varying(16) NOT NULL,
    public_url text,
    whatsapp_recipient character varying,
    sent_at timestamp without time zone,
    viewed_at timestamp without time zone,
    submitted_at timestamp without time zone,
    expires_at timestamp without time zone,
    used_at timestamp without time zone,
    revoked_at timestamp without time zone,
    superseded_at timestamp without time zone,
    expired_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: customer_approval_requests

CREATE TABLE public.customer_approval_requests (
    id character varying(20) NOT NULL,
    branch_id character varying,
    queue_job_id character varying(36),
    job_card_id character varying(36) NOT NULL,
    job_card_number character varying,
    customer_name character varying,
    customer_mobile character varying,
    customer_email character varying,
    vehicle_number character varying,
    vehicle_model character varying,
    service_type character varying,
    complaint text,
    showroom_json text,
    status character varying(20) NOT NULL,
    token_hash character varying(64),
    expires_at timestamp without time zone,
    current_version_no integer NOT NULL,
    active_link_id character varying,
    editing boolean NOT NULL,
    last_sent_at timestamp without time zone,
    last_viewed_at timestamp without time zone,
    last_submitted_at timestamp without time zone,
    retention_expires_at timestamp without time zone,
    deleted_at timestamp without time zone,
    superseded_count integer NOT NULL,
    customer_note text,
    original_total_cost double precision NOT NULL,
    original_total_minutes integer NOT NULL,
    approved_total_cost double precision NOT NULL,
    approved_total_minutes integer NOT NULL,
    estimated_service_cost_total double precision NOT NULL,
    estimated_labour_cost_total double precision NOT NULL,
    preview_confirmed boolean NOT NULL,
    previewed_at timestamp without time zone,
    whatsapp_status character varying,
    whatsapp_error text,
    whatsapp_sent_at timestamp without time zone,
    whatsapp_message_id character varying,
    created_by character varying(36),
    sent_by character varying(36),
    sent_at timestamp without time zone,
    viewed_at timestamp without time zone,
    submitted_at timestamp without time zone,
    cancelled_at timestamp without time zone,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: customer_approval_versions

CREATE TABLE public.customer_approval_versions (
    id character varying(36) NOT NULL,
    approval_request_id character varying(20) NOT NULL,
    version_no integer NOT NULL,
    status character varying(20) NOT NULL,
    snapshot_json text,
    item_snapshot_json text,
    customer_snapshot_json text,
    vehicle_snapshot_json text,
    estimated_service_cost_total double precision NOT NULL,
    estimated_labour_cost_total double precision NOT NULL,
    estimated_total_cost double precision NOT NULL,
    item_count integer NOT NULL,
    missing_cost_count integer NOT NULL,
    customer_response_json text,
    customer_remarks text,
    response_status character varying(20),
    response_payload_json text,
    created_by_admin_id character varying,
    created_by_admin_name character varying,
    previewed_at timestamp without time zone,
    sent_at timestamp without time zone,
    viewed_at timestamp without time zone,
    submitted_at timestamp without time zone,
    superseded_at timestamp without time zone,
    expired_at timestamp without time zone,
    revoked_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: customer_watch_sessions

CREATE TABLE public.customer_watch_sessions (
    id character varying(20) NOT NULL,
    job_card_id character varying(36) NOT NULL,
    service_session_id character varying(20),
    branch_id character varying,
    bay_id character varying(36),
    customer_name character varying,
    customer_mobile character varying,
    vehicle_number character varying,
    decision public.watchdecision NOT NULL,
    status public.watchstatus NOT NULL,
    token_hash character varying(64),
    reason text,
    created_by character varying(36),
    reverted_by character varying(36),
    whatsapp_sent_at timestamp without time zone,
    whatsapp_status character varying,
    whatsapp_message_id character varying,
    expires_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: imported_files

CREATE TABLE public.imported_files (
    id character varying(36) NOT NULL,
    file_name character varying NOT NULL,
    file_type character varying NOT NULL,
    uploaded_by character varying(36),
    uploaded_by_name character varying,
    status character varying NOT NULL,
    total_records integer NOT NULL,
    total_rows integer NOT NULL,
    total_codes integer NOT NULL,
    dup_skipped integer NOT NULL,
    size_bytes integer NOT NULL,
    version integer NOT NULL,
    history json,
    created_at timestamp without time zone NOT NULL
);

-- table: integration_settings

CREATE TABLE public.integration_settings (
    id character varying(36) NOT NULL,
    provider character varying(32) NOT NULL,
    branch_id character varying,
    config_json text,
    secret_json text,
    enabled boolean NOT NULL,
    status character varying(20) NOT NULL,
    last_tested_at timestamp without time zone,
    last_success_at timestamp without time zone,
    last_error text,
    created_by character varying(36),
    updated_by character varying(36),
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: job_cards

CREATE TABLE public.job_cards (
    id character varying(36) NOT NULL,
    job_card_number character varying NOT NULL,
    vehicle_number character varying,
    vehicle_model character varying,
    chassis_number character varying,
    engine_number character varying,
    km_reading character varying,
    customer_name character varying,
    customer_mobile character varying,
    customer_email character varying,
    customer_id character varying(36),
    customer_address character varying,
    service_type character varying,
    repair_type character varying,
    estimated_cost double precision,
    estimated_minutes integer NOT NULL,
    complaint character varying,
    notes character varying,
    services json,
    parts json,
    estimate_status character varying,
    extraction_confidence double precision,
    source_type character varying NOT NULL,
    original_pdf_url character varying,
    branch_id character varying,
    created_by character varying(36),
    created_at timestamp without time zone NOT NULL
);

-- table: job_queue

CREATE TABLE public.job_queue (
    id character varying(36) NOT NULL,
    job_card_id character varying(36) NOT NULL,
    worker_id character varying(36) NOT NULL,
    bay_id character varying(36),
    queue_position integer NOT NULL,
    status public.queuestatus NOT NULL,
    priority public.priority NOT NULL,
    created_at timestamp without time zone NOT NULL
);

-- table: leave_requests

CREATE TABLE public.leave_requests (
    id character varying(36) NOT NULL,
    worker_id character varying(36) NOT NULL,
    from_date date NOT NULL,
    to_date date NOT NULL,
    days integer NOT NULL,
    leave_type character varying NOT NULL,
    reason character varying NOT NULL,
    status public.leavestatus NOT NULL,
    decided_by character varying(36),
    decided_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: notifications

CREATE TABLE public.notifications (
    id character varying(36) NOT NULL,
    customer_id character varying(36) NOT NULL,
    service_session_id character varying,
    type character varying NOT NULL,
    message character varying NOT NULL,
    channels character varying NOT NULL,
    read boolean NOT NULL,
    created_at timestamp without time zone NOT NULL
);

-- table: parts_master

CREATE TABLE public.parts_master (
    id character varying(36) NOT NULL,
    product_code character varying,
    part_number character varying,
    part_name character varying NOT NULL,
    model character varying,
    unit_value double precision NOT NULL,
    unit_time double precision NOT NULL,
    estimated_time double precision NOT NULL,
    source_file_id character varying(36),
    source_file_name character varying,
    imported_by character varying,
    created_at timestamp without time zone NOT NULL,
    updated_at timestamp without time zone NOT NULL
);

-- table: recording_sessions

CREATE TABLE public.recording_sessions (
    id character varying(20) NOT NULL,
    service_session_id character varying(20) NOT NULL,
    worker_id character varying(36),
    customer_id character varying(36),
    job_card_id character varying(36),
    video_url character varying,
    video_path character varying,
    file_size integer,
    drive_file_id character varying,
    drive_url character varying,
    upload_status character varying(20),
    upload_attempts integer NOT NULL,
    upload_error character varying,
    uploaded_at timestamp without time zone,
    delete_error character varying,
    last_verified_at timestamp without time zone,
    recording_start timestamp without time zone,
    recording_end timestamp without time zone,
    duration_seconds integer NOT NULL,
    created_at timestamp without time zone,
    expiry_date timestamp without time zone,
    status public.recordingstatus NOT NULL,
    is_deleted boolean NOT NULL
);

-- table: service_sessions

CREATE TABLE public.service_sessions (
    id character varying(20) NOT NULL,
    job_card_id character varying(36) NOT NULL,
    worker_id character varying(36) NOT NULL,
    bay_id character varying(36) NOT NULL,
    customer_id character varying(36),
    status public.sessionstatus NOT NULL,
    start_time timestamp without time zone,
    end_time timestamp without time zone,
    estimated_duration integer NOT NULL,
    actual_duration integer,
    overtime_duration integer,
    created_at timestamp without time zone NOT NULL
);

-- table: test_drive_points

CREATE TABLE public.test_drive_points (
    id character varying(36) NOT NULL,
    session_id character varying(36) NOT NULL,
    sequence_no integer NOT NULL,
    latitude double precision,
    longitude double precision,
    "timestamp" timestamp without time zone,
    speed_kmh double precision,
    computed_speed_kmh double precision,
    accuracy_meters double precision,
    heading double precision,
    altitude double precision,
    source character varying NOT NULL,
    is_valid boolean NOT NULL,
    validation_error character varying,
    created_at timestamp without time zone NOT NULL
);

-- table: test_drive_sessions

CREATE TABLE public.test_drive_sessions (
    id character varying(36) NOT NULL,
    service_session_id character varying(20),
    job_card_id character varying(36),
    job_card_number character varying,
    queue_id character varying,
    worker_id character varying(36) NOT NULL,
    branch_id character varying,
    worker_name character varying,
    service_worker_name character varying,
    customer_name character varying,
    bike_model character varying,
    bike_registration character varying,
    assigned_by_admin_id character varying(36),
    assigned_at timestamp without time zone,
    started_at timestamp without time zone,
    ended_at timestamp without time zone,
    status public.testdrivestatus NOT NULL,
    approval_status character varying NOT NULL,
    worker_approved_at timestamp without time zone,
    worker_approved_device_id character varying,
    worker_approved_user_agent character varying,
    device_connected_at timestamp without time zone,
    last_device_heartbeat_at timestamp without time zone,
    device_status character varying NOT NULL,
    admin_completed_by character varying,
    admin_completed_at timestamp without time zone,
    start_latitude double precision,
    start_longitude double precision,
    end_latitude double precision,
    end_longitude double precision,
    total_duration_seconds integer,
    moving_duration_seconds integer,
    stop_duration_seconds integer,
    total_distance_km double precision,
    average_speed_kmh double precision,
    max_speed_kmh double precision,
    stop_count integer,
    point_count integer,
    route_image_path character varying,
    route_image_url character varying,
    notes character varying,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: test_drive_stops

CREATE TABLE public.test_drive_stops (
    id character varying(36) NOT NULL,
    session_id character varying(36) NOT NULL,
    start_time timestamp without time zone,
    end_time timestamp without time zone,
    duration_seconds integer,
    latitude double precision,
    longitude double precision,
    point_count integer,
    radius_meters double precision,
    address character varying,
    created_at timestamp without time zone NOT NULL
);

-- table: timer_devices

CREATE TABLE public.timer_devices (
    id character varying(36) NOT NULL,
    bay_id character varying(36) NOT NULL,
    timer_id character varying(40) NOT NULL,
    name character varying,
    ip_address character varying,
    firmware_version character varying,
    enabled boolean NOT NULL,
    last_seen timestamp without time zone,
    last_command character varying(40),
    last_command_at timestamp without time zone,
    last_error character varying,
    created_at timestamp without time zone
);

-- table: unit_conversion_settings

CREATE TABLE public.unit_conversion_settings (
    id character varying(36) NOT NULL,
    value_minutes double precision NOT NULL,
    previous_value double precision,
    changed_by character varying(36),
    changed_at timestamp without time zone NOT NULL,
    records_affected integer NOT NULL
);

-- table: users

CREATE TABLE public.users (
    id character varying(36) NOT NULL,
    name character varying NOT NULL,
    email character varying,
    mobile character varying,
    role public.userrole NOT NULL,
    branch_id character varying,
    employee_id character varying,
    company_id character varying,
    pf_number character varying,
    aadhaar character varying,
    department character varying,
    designation character varying,
    address character varying,
    emergency_contact character varying,
    dob date,
    joining_date date,
    username character varying,
    hashed_password character varying,
    last_login timestamp without time zone,
    profile_photo_url character varying,
    status character varying NOT NULL,
    created_at timestamp without time zone NOT NULL
);

-- table: vehicle_intake_entries

CREATE TABLE public.vehicle_intake_entries (
    id character varying(36) NOT NULL,
    intake_no character varying(24) NOT NULL,
    branch_id character varying,
    worker_id character varying(36),
    worker_name character varying,
    bike_number_raw character varying,
    bike_number_normalized character varying(32),
    customer_name character varying,
    phone_number character varying,
    whatsapp_number character varying,
    email character varying,
    address text,
    engine_number character varying,
    chassis_number character varying,
    complaint_description text,
    status character varying(16) NOT NULL,
    linked_job_id character varying(36),
    linked_job_card_id character varying(36),
    linked_assignment_id character varying(36),
    linked_by_admin_id character varying,
    linked_by_admin_name character varying,
    linked_at timestamp without time zone,
    submitted_at timestamp without time zone,
    updated_at timestamp without time zone,
    expires_at timestamp without time zone,
    deleted_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: vehicle_intake_events

CREATE TABLE public.vehicle_intake_events (
    id character varying(36) NOT NULL,
    intake_entry_id character varying(36),
    actor_type character varying(12),
    actor_id character varying,
    actor_name character varying,
    event_type character varying(40),
    message text,
    metadata_json text,
    created_at timestamp without time zone NOT NULL
);

-- table: vehicle_intake_media

CREATE TABLE public.vehicle_intake_media (
    id character varying(36) NOT NULL,
    intake_entry_id character varying(36) NOT NULL,
    branch_id character varying,
    bike_number_normalized character varying(32),
    media_type character varying(8) NOT NULL,
    file_path character varying(512),
    thumbnail_path character varying(512),
    mime_type character varying,
    original_filename character varying,
    size_bytes integer,
    duration_seconds integer,
    caption text,
    uploaded_by_worker_id character varying,
    uploaded_by_worker_name character varying,
    status character varying(16) NOT NULL,
    revoked_at timestamp without time zone,
    revoked_by_id character varying,
    revoked_by_name character varying,
    deleted_at timestamp without time zone,
    expires_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- table: worker_transition_delay_reasons

CREATE TABLE public.worker_transition_delay_reasons (
    id character varying(36) NOT NULL,
    branch_id character varying,
    worker_id character varying(36),
    worker_name character varying,
    date character varying(10),
    prev_session_id character varying(36),
    prev_job_card_id character varying(36),
    prev_job_no character varying,
    prev_bay_number integer,
    next_session_id character varying(36),
    next_job_card_id character varying(36),
    next_job_no character varying,
    next_bay_number integer,
    prev_completed_at timestamp without time zone,
    next_assigned_at timestamp without time zone,
    next_started_at timestamp without time zone,
    assignment_delay_minutes integer,
    start_delay_minutes integer,
    transition_gap_minutes integer,
    threshold_status character varying(12),
    reason_category character varying(40),
    reason_note text,
    responsible_type character varying(16),
    marked_by_admin_id character varying,
    marked_by_admin_name character varying,
    marked_by_role character varying(12),
    marked_at timestamp without time zone,
    updated_at timestamp without time zone,
    created_at timestamp without time zone NOT NULL
);

-- constraint: audit_logs audit_logs_pkey

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);

-- constraint: barricade_bill_approvals barricade_bill_approvals_pkey

ALTER TABLE ONLY public.barricade_bill_approvals
    ADD CONSTRAINT barricade_bill_approvals_pkey PRIMARY KEY (id);

-- constraint: barricade_camera_configs barricade_camera_configs_pkey

ALTER TABLE ONLY public.barricade_camera_configs
    ADD CONSTRAINT barricade_camera_configs_pkey PRIMARY KEY (id);

-- constraint: barricade_controller_configs barricade_controller_configs_pkey

ALTER TABLE ONLY public.barricade_controller_configs
    ADD CONSTRAINT barricade_controller_configs_pkey PRIMARY KEY (id);

-- constraint: barricade_decision_logs barricade_decision_logs_pkey

ALTER TABLE ONLY public.barricade_decision_logs
    ADD CONSTRAINT barricade_decision_logs_pkey PRIMARY KEY (id);

-- constraint: barricade_events barricade_events_pkey

ALTER TABLE ONLY public.barricade_events
    ADD CONSTRAINT barricade_events_pkey PRIMARY KEY (id);

-- constraint: barricade_media barricade_media_pkey

ALTER TABLE ONLY public.barricade_media
    ADD CONSTRAINT barricade_media_pkey PRIMARY KEY (id);

-- constraint: barricade_temporary_approvals barricade_temporary_approvals_pkey

ALTER TABLE ONLY public.barricade_temporary_approvals
    ADD CONSTRAINT barricade_temporary_approvals_pkey PRIMARY KEY (id);

-- constraint: bay_cameras bay_cameras_bay_id_key

ALTER TABLE ONLY public.bay_cameras
    ADD CONSTRAINT bay_cameras_bay_id_key UNIQUE (bay_id);

-- constraint: bay_cameras bay_cameras_pkey

ALTER TABLE ONLY public.bay_cameras
    ADD CONSTRAINT bay_cameras_pkey PRIMARY KEY (id);

-- constraint: bay_temp_assignments bay_temp_assignments_pkey

ALTER TABLE ONLY public.bay_temp_assignments
    ADD CONSTRAINT bay_temp_assignments_pkey PRIMARY KEY (id);

-- constraint: bays bays_pkey

ALTER TABLE ONLY public.bays
    ADD CONSTRAINT bays_pkey PRIMARY KEY (id);

-- constraint: branches branches_pkey

ALTER TABLE ONLY public.branches
    ADD CONSTRAINT branches_pkey PRIMARY KEY (id);

-- constraint: camera_sessions camera_sessions_pkey

ALTER TABLE ONLY public.camera_sessions
    ADD CONSTRAINT camera_sessions_pkey PRIMARY KEY (id);

-- constraint: customer_approval_audit_events customer_approval_audit_events_pkey

ALTER TABLE ONLY public.customer_approval_audit_events
    ADD CONSTRAINT customer_approval_audit_events_pkey PRIMARY KEY (id);

-- constraint: customer_approval_items customer_approval_items_pkey

ALTER TABLE ONLY public.customer_approval_items
    ADD CONSTRAINT customer_approval_items_pkey PRIMARY KEY (id);

-- constraint: customer_approval_links customer_approval_links_pkey

ALTER TABLE ONLY public.customer_approval_links
    ADD CONSTRAINT customer_approval_links_pkey PRIMARY KEY (id);

-- constraint: customer_approval_requests customer_approval_requests_pkey

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_pkey PRIMARY KEY (id);

-- constraint: customer_approval_requests customer_approval_requests_token_hash_key

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_token_hash_key UNIQUE (token_hash);

-- constraint: customer_approval_versions customer_approval_versions_pkey

ALTER TABLE ONLY public.customer_approval_versions
    ADD CONSTRAINT customer_approval_versions_pkey PRIMARY KEY (id);

-- constraint: customer_watch_sessions customer_watch_sessions_pkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_pkey PRIMARY KEY (id);

-- constraint: customer_watch_sessions customer_watch_sessions_token_hash_key

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_token_hash_key UNIQUE (token_hash);

-- constraint: imported_files imported_files_pkey

ALTER TABLE ONLY public.imported_files
    ADD CONSTRAINT imported_files_pkey PRIMARY KEY (id);

-- constraint: integration_settings integration_settings_pkey

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT integration_settings_pkey PRIMARY KEY (id);

-- constraint: job_cards job_cards_job_card_number_key

ALTER TABLE ONLY public.job_cards
    ADD CONSTRAINT job_cards_job_card_number_key UNIQUE (job_card_number);

-- constraint: job_cards job_cards_pkey

ALTER TABLE ONLY public.job_cards
    ADD CONSTRAINT job_cards_pkey PRIMARY KEY (id);

-- constraint: job_queue job_queue_pkey

ALTER TABLE ONLY public.job_queue
    ADD CONSTRAINT job_queue_pkey PRIMARY KEY (id);

-- constraint: leave_requests leave_requests_pkey

ALTER TABLE ONLY public.leave_requests
    ADD CONSTRAINT leave_requests_pkey PRIMARY KEY (id);

-- constraint: notifications notifications_pkey

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);

-- constraint: parts_master parts_master_pkey

ALTER TABLE ONLY public.parts_master
    ADD CONSTRAINT parts_master_pkey PRIMARY KEY (id);

-- constraint: recording_sessions recording_sessions_pkey

ALTER TABLE ONLY public.recording_sessions
    ADD CONSTRAINT recording_sessions_pkey PRIMARY KEY (id);

-- constraint: service_sessions service_sessions_pkey

ALTER TABLE ONLY public.service_sessions
    ADD CONSTRAINT service_sessions_pkey PRIMARY KEY (id);

-- constraint: test_drive_points test_drive_points_pkey

ALTER TABLE ONLY public.test_drive_points
    ADD CONSTRAINT test_drive_points_pkey PRIMARY KEY (id);

-- constraint: test_drive_sessions test_drive_sessions_pkey

ALTER TABLE ONLY public.test_drive_sessions
    ADD CONSTRAINT test_drive_sessions_pkey PRIMARY KEY (id);

-- constraint: test_drive_stops test_drive_stops_pkey

ALTER TABLE ONLY public.test_drive_stops
    ADD CONSTRAINT test_drive_stops_pkey PRIMARY KEY (id);

-- constraint: timer_devices timer_devices_bay_id_key

ALTER TABLE ONLY public.timer_devices
    ADD CONSTRAINT timer_devices_bay_id_key UNIQUE (bay_id);

-- constraint: timer_devices timer_devices_pkey

ALTER TABLE ONLY public.timer_devices
    ADD CONSTRAINT timer_devices_pkey PRIMARY KEY (id);

-- constraint: unit_conversion_settings unit_conversion_settings_pkey

ALTER TABLE ONLY public.unit_conversion_settings
    ADD CONSTRAINT unit_conversion_settings_pkey PRIMARY KEY (id);

-- constraint: integration_settings uq_integration_provider_scope

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT uq_integration_provider_scope UNIQUE (provider, branch_id);

-- constraint: worker_transition_delay_reasons uq_worker_transition_pair

ALTER TABLE ONLY public.worker_transition_delay_reasons
    ADD CONSTRAINT uq_worker_transition_pair UNIQUE (branch_id, worker_id, prev_session_id, next_session_id);

-- constraint: users users_pkey

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);

-- constraint: users users_username_key

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_username_key UNIQUE (username);

-- constraint: vehicle_intake_entries vehicle_intake_entries_intake_no_key

ALTER TABLE ONLY public.vehicle_intake_entries
    ADD CONSTRAINT vehicle_intake_entries_intake_no_key UNIQUE (intake_no);

-- constraint: vehicle_intake_entries vehicle_intake_entries_pkey

ALTER TABLE ONLY public.vehicle_intake_entries
    ADD CONSTRAINT vehicle_intake_entries_pkey PRIMARY KEY (id);

-- constraint: vehicle_intake_events vehicle_intake_events_pkey

ALTER TABLE ONLY public.vehicle_intake_events
    ADD CONSTRAINT vehicle_intake_events_pkey PRIMARY KEY (id);

-- constraint: vehicle_intake_media vehicle_intake_media_pkey

ALTER TABLE ONLY public.vehicle_intake_media
    ADD CONSTRAINT vehicle_intake_media_pkey PRIMARY KEY (id);

-- constraint: worker_transition_delay_reasons worker_transition_delay_reasons_pkey

ALTER TABLE ONLY public.worker_transition_delay_reasons
    ADD CONSTRAINT worker_transition_delay_reasons_pkey PRIMARY KEY (id);

-- index: ix_barricade_bill_approvals_bill_no

CREATE INDEX ix_barricade_bill_approvals_bill_no ON public.barricade_bill_approvals USING btree (bill_no);

-- index: ix_barricade_bill_approvals_branch_id

CREATE INDEX ix_barricade_bill_approvals_branch_id ON public.barricade_bill_approvals USING btree (branch_id);

-- index: ix_barricade_bill_approvals_vehicle_number_normalized

CREATE INDEX ix_barricade_bill_approvals_vehicle_number_normalized ON public.barricade_bill_approvals USING btree (vehicle_number_normalized);

-- index: ix_barricade_camera_configs_branch_id

CREATE INDEX ix_barricade_camera_configs_branch_id ON public.barricade_camera_configs USING btree (branch_id);

-- index: ix_barricade_camera_configs_direction

CREATE INDEX ix_barricade_camera_configs_direction ON public.barricade_camera_configs USING btree (direction);

-- index: ix_barricade_controller_configs_branch_id

CREATE INDEX ix_barricade_controller_configs_branch_id ON public.barricade_controller_configs USING btree (branch_id);

-- index: ix_barricade_decision_logs_event_id

CREATE INDEX ix_barricade_decision_logs_event_id ON public.barricade_decision_logs USING btree (event_id);

-- index: ix_barricade_events_branch_id

CREATE INDEX ix_barricade_events_branch_id ON public.barricade_events USING btree (branch_id);

-- index: ix_barricade_events_camera_config_id

CREATE INDEX ix_barricade_events_camera_config_id ON public.barricade_events USING btree (camera_config_id);

-- index: ix_barricade_events_direction

CREATE INDEX ix_barricade_events_direction ON public.barricade_events USING btree (direction);

-- index: ix_barricade_events_event_no

CREATE UNIQUE INDEX ix_barricade_events_event_no ON public.barricade_events USING btree (event_no);

-- index: ix_barricade_events_event_time

CREATE INDEX ix_barricade_events_event_time ON public.barricade_events USING btree (event_time);

-- index: ix_barricade_events_linked_job_card_id

CREATE INDEX ix_barricade_events_linked_job_card_id ON public.barricade_events USING btree (linked_job_card_id);

-- index: ix_barricade_events_status

CREATE INDEX ix_barricade_events_status ON public.barricade_events USING btree (status);

-- index: ix_barricade_events_vehicle_number_normalized

CREATE INDEX ix_barricade_events_vehicle_number_normalized ON public.barricade_events USING btree (vehicle_number_normalized);

-- index: ix_barricade_media_branch_id

CREATE INDEX ix_barricade_media_branch_id ON public.barricade_media USING btree (branch_id);

-- index: ix_barricade_media_event_id

CREATE INDEX ix_barricade_media_event_id ON public.barricade_media USING btree (event_id);

-- index: ix_barricade_media_expires_at

CREATE INDEX ix_barricade_media_expires_at ON public.barricade_media USING btree (expires_at);

-- index: ix_barricade_media_status

CREATE INDEX ix_barricade_media_status ON public.barricade_media USING btree (status);

-- index: ix_barricade_temporary_approvals_branch_id

CREATE INDEX ix_barricade_temporary_approvals_branch_id ON public.barricade_temporary_approvals USING btree (branch_id);

-- index: ix_barricade_temporary_approvals_status

CREATE INDEX ix_barricade_temporary_approvals_status ON public.barricade_temporary_approvals USING btree (status);

-- index: ix_barricade_temporary_approvals_vehicle_number_normalized

CREATE INDEX ix_barricade_temporary_approvals_vehicle_number_normalized ON public.barricade_temporary_approvals USING btree (vehicle_number_normalized);

-- index: ix_customer_approval_audit_events_approval_request_id

CREATE INDEX ix_customer_approval_audit_events_approval_request_id ON public.customer_approval_audit_events USING btree (approval_request_id);

-- index: ix_customer_approval_items_approval_request_id

CREATE INDEX ix_customer_approval_items_approval_request_id ON public.customer_approval_items USING btree (approval_request_id);

-- index: ix_customer_approval_links_approval_request_id

CREATE INDEX ix_customer_approval_links_approval_request_id ON public.customer_approval_links USING btree (approval_request_id);

-- index: ix_customer_approval_links_expires_at

CREATE INDEX ix_customer_approval_links_expires_at ON public.customer_approval_links USING btree (expires_at);

-- index: ix_customer_approval_links_status

CREATE INDEX ix_customer_approval_links_status ON public.customer_approval_links USING btree (status);

-- index: ix_customer_approval_links_token_hash

CREATE UNIQUE INDEX ix_customer_approval_links_token_hash ON public.customer_approval_links USING btree (token_hash);

-- index: ix_customer_approval_requests_branch_id

CREATE INDEX ix_customer_approval_requests_branch_id ON public.customer_approval_requests USING btree (branch_id);

-- index: ix_customer_approval_requests_job_card_id

CREATE INDEX ix_customer_approval_requests_job_card_id ON public.customer_approval_requests USING btree (job_card_id);

-- index: ix_customer_approval_requests_queue_job_id

CREATE INDEX ix_customer_approval_requests_queue_job_id ON public.customer_approval_requests USING btree (queue_job_id);

-- index: ix_customer_approval_requests_retention_expires_at

CREATE INDEX ix_customer_approval_requests_retention_expires_at ON public.customer_approval_requests USING btree (retention_expires_at);

-- index: ix_customer_approval_requests_status

CREATE INDEX ix_customer_approval_requests_status ON public.customer_approval_requests USING btree (status);

-- index: ix_customer_approval_versions_approval_request_id

CREATE INDEX ix_customer_approval_versions_approval_request_id ON public.customer_approval_versions USING btree (approval_request_id);

-- index: ix_customer_approval_versions_status

CREATE INDEX ix_customer_approval_versions_status ON public.customer_approval_versions USING btree (status);

-- index: ix_customer_approval_versions_version_no

CREATE INDEX ix_customer_approval_versions_version_no ON public.customer_approval_versions USING btree (version_no);

-- index: ix_customer_watch_sessions_branch_id

CREATE INDEX ix_customer_watch_sessions_branch_id ON public.customer_watch_sessions USING btree (branch_id);

-- index: ix_customer_watch_sessions_job_card_id

CREATE INDEX ix_customer_watch_sessions_job_card_id ON public.customer_watch_sessions USING btree (job_card_id);

-- index: ix_customer_watch_sessions_service_session_id

CREATE INDEX ix_customer_watch_sessions_service_session_id ON public.customer_watch_sessions USING btree (service_session_id);

-- index: ix_customer_watch_sessions_status

CREATE INDEX ix_customer_watch_sessions_status ON public.customer_watch_sessions USING btree (status);

-- index: ix_integration_settings_branch_id

CREATE INDEX ix_integration_settings_branch_id ON public.integration_settings USING btree (branch_id);

-- index: ix_integration_settings_provider

CREATE INDEX ix_integration_settings_provider ON public.integration_settings USING btree (provider);

-- index: ix_test_drive_points_session_id

CREATE INDEX ix_test_drive_points_session_id ON public.test_drive_points USING btree (session_id);

-- index: ix_test_drive_stops_session_id

CREATE INDEX ix_test_drive_stops_session_id ON public.test_drive_stops USING btree (session_id);

-- index: ix_vehicle_intake_entries_bike_number_normalized

CREATE INDEX ix_vehicle_intake_entries_bike_number_normalized ON public.vehicle_intake_entries USING btree (bike_number_normalized);

-- index: ix_vehicle_intake_entries_branch_id

CREATE INDEX ix_vehicle_intake_entries_branch_id ON public.vehicle_intake_entries USING btree (branch_id);

-- index: ix_vehicle_intake_entries_linked_job_card_id

CREATE INDEX ix_vehicle_intake_entries_linked_job_card_id ON public.vehicle_intake_entries USING btree (linked_job_card_id);

-- index: ix_vehicle_intake_entries_linked_job_id

CREATE INDEX ix_vehicle_intake_entries_linked_job_id ON public.vehicle_intake_entries USING btree (linked_job_id);

-- index: ix_vehicle_intake_entries_status

CREATE INDEX ix_vehicle_intake_entries_status ON public.vehicle_intake_entries USING btree (status);

-- index: ix_vehicle_intake_entries_submitted_at

CREATE INDEX ix_vehicle_intake_entries_submitted_at ON public.vehicle_intake_entries USING btree (submitted_at);

-- index: ix_vehicle_intake_entries_worker_id

CREATE INDEX ix_vehicle_intake_entries_worker_id ON public.vehicle_intake_entries USING btree (worker_id);

-- index: ix_vehicle_intake_events_intake_entry_id

CREATE INDEX ix_vehicle_intake_events_intake_entry_id ON public.vehicle_intake_events USING btree (intake_entry_id);

-- index: ix_vehicle_intake_media_bike_number_normalized

CREATE INDEX ix_vehicle_intake_media_bike_number_normalized ON public.vehicle_intake_media USING btree (bike_number_normalized);

-- index: ix_vehicle_intake_media_branch_id

CREATE INDEX ix_vehicle_intake_media_branch_id ON public.vehicle_intake_media USING btree (branch_id);

-- index: ix_vehicle_intake_media_expires_at

CREATE INDEX ix_vehicle_intake_media_expires_at ON public.vehicle_intake_media USING btree (expires_at);

-- index: ix_vehicle_intake_media_intake_entry_id

CREATE INDEX ix_vehicle_intake_media_intake_entry_id ON public.vehicle_intake_media USING btree (intake_entry_id);

-- index: ix_vehicle_intake_media_status

CREATE INDEX ix_vehicle_intake_media_status ON public.vehicle_intake_media USING btree (status);

-- index: ix_worker_transition_delay_reasons_branch_id

CREATE INDEX ix_worker_transition_delay_reasons_branch_id ON public.worker_transition_delay_reasons USING btree (branch_id);

-- index: ix_worker_transition_delay_reasons_date

CREATE INDEX ix_worker_transition_delay_reasons_date ON public.worker_transition_delay_reasons USING btree (date);

-- index: ix_worker_transition_delay_reasons_next_session_id

CREATE INDEX ix_worker_transition_delay_reasons_next_session_id ON public.worker_transition_delay_reasons USING btree (next_session_id);

-- index: ix_worker_transition_delay_reasons_prev_session_id

CREATE INDEX ix_worker_transition_delay_reasons_prev_session_id ON public.worker_transition_delay_reasons USING btree (prev_session_id);

-- index: ix_worker_transition_delay_reasons_worker_id

CREATE INDEX ix_worker_transition_delay_reasons_worker_id ON public.worker_transition_delay_reasons USING btree (worker_id);

-- fk constraint: audit_logs audit_logs_changed_by_fkey

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES public.users(id);

-- fk constraint: barricade_bill_approvals barricade_bill_approvals_branch_id_fkey

ALTER TABLE ONLY public.barricade_bill_approvals
    ADD CONSTRAINT barricade_bill_approvals_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: barricade_camera_configs barricade_camera_configs_branch_id_fkey

ALTER TABLE ONLY public.barricade_camera_configs
    ADD CONSTRAINT barricade_camera_configs_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: barricade_controller_configs barricade_controller_configs_branch_id_fkey

ALTER TABLE ONLY public.barricade_controller_configs
    ADD CONSTRAINT barricade_controller_configs_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: barricade_events barricade_events_branch_id_fkey

ALTER TABLE ONLY public.barricade_events
    ADD CONSTRAINT barricade_events_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: barricade_media barricade_media_event_id_fkey

ALTER TABLE ONLY public.barricade_media
    ADD CONSTRAINT barricade_media_event_id_fkey FOREIGN KEY (event_id) REFERENCES public.barricade_events(id);

-- fk constraint: barricade_temporary_approvals barricade_temporary_approvals_branch_id_fkey

ALTER TABLE ONLY public.barricade_temporary_approvals
    ADD CONSTRAINT barricade_temporary_approvals_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: bay_cameras bay_cameras_bay_id_fkey

ALTER TABLE ONLY public.bay_cameras
    ADD CONSTRAINT bay_cameras_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: bay_temp_assignments bay_temp_assignments_bay_id_fkey

ALTER TABLE ONLY public.bay_temp_assignments
    ADD CONSTRAINT bay_temp_assignments_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: bay_temp_assignments bay_temp_assignments_replacement_worker_id_fkey

ALTER TABLE ONLY public.bay_temp_assignments
    ADD CONSTRAINT bay_temp_assignments_replacement_worker_id_fkey FOREIGN KEY (replacement_worker_id) REFERENCES public.users(id);

-- fk constraint: bays bays_branch_id_fkey

ALTER TABLE ONLY public.bays
    ADD CONSTRAINT bays_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: bays bays_primary_worker_id_fkey

ALTER TABLE ONLY public.bays
    ADD CONSTRAINT bays_primary_worker_id_fkey FOREIGN KEY (primary_worker_id) REFERENCES public.users(id);

-- fk constraint: camera_sessions camera_sessions_bay_id_fkey

ALTER TABLE ONLY public.camera_sessions
    ADD CONSTRAINT camera_sessions_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: camera_sessions camera_sessions_service_session_id_fkey

ALTER TABLE ONLY public.camera_sessions
    ADD CONSTRAINT camera_sessions_service_session_id_fkey FOREIGN KEY (service_session_id) REFERENCES public.service_sessions(id) ON DELETE CASCADE;

-- fk constraint: customer_approval_audit_events customer_approval_audit_events_approval_request_id_fkey

ALTER TABLE ONLY public.customer_approval_audit_events
    ADD CONSTRAINT customer_approval_audit_events_approval_request_id_fkey FOREIGN KEY (approval_request_id) REFERENCES public.customer_approval_requests(id);

-- fk constraint: customer_approval_items customer_approval_items_approval_request_id_fkey

ALTER TABLE ONLY public.customer_approval_items
    ADD CONSTRAINT customer_approval_items_approval_request_id_fkey FOREIGN KEY (approval_request_id) REFERENCES public.customer_approval_requests(id);

-- fk constraint: customer_approval_links customer_approval_links_approval_request_id_fkey

ALTER TABLE ONLY public.customer_approval_links
    ADD CONSTRAINT customer_approval_links_approval_request_id_fkey FOREIGN KEY (approval_request_id) REFERENCES public.customer_approval_requests(id);

-- fk constraint: customer_approval_requests customer_approval_requests_branch_id_fkey

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: customer_approval_requests customer_approval_requests_created_by_fkey

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);

-- fk constraint: customer_approval_requests customer_approval_requests_job_card_id_fkey

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_job_card_id_fkey FOREIGN KEY (job_card_id) REFERENCES public.job_cards(id);

-- fk constraint: customer_approval_requests customer_approval_requests_queue_job_id_fkey

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_queue_job_id_fkey FOREIGN KEY (queue_job_id) REFERENCES public.job_queue(id);

-- fk constraint: customer_approval_requests customer_approval_requests_sent_by_fkey

ALTER TABLE ONLY public.customer_approval_requests
    ADD CONSTRAINT customer_approval_requests_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.users(id);

-- fk constraint: customer_approval_versions customer_approval_versions_approval_request_id_fkey

ALTER TABLE ONLY public.customer_approval_versions
    ADD CONSTRAINT customer_approval_versions_approval_request_id_fkey FOREIGN KEY (approval_request_id) REFERENCES public.customer_approval_requests(id);

-- fk constraint: customer_watch_sessions customer_watch_sessions_bay_id_fkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: customer_watch_sessions customer_watch_sessions_branch_id_fkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: customer_watch_sessions customer_watch_sessions_created_by_fkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);

-- fk constraint: customer_watch_sessions customer_watch_sessions_job_card_id_fkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_job_card_id_fkey FOREIGN KEY (job_card_id) REFERENCES public.job_cards(id);

-- fk constraint: customer_watch_sessions customer_watch_sessions_reverted_by_fkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_reverted_by_fkey FOREIGN KEY (reverted_by) REFERENCES public.users(id);

-- fk constraint: customer_watch_sessions customer_watch_sessions_service_session_id_fkey

ALTER TABLE ONLY public.customer_watch_sessions
    ADD CONSTRAINT customer_watch_sessions_service_session_id_fkey FOREIGN KEY (service_session_id) REFERENCES public.service_sessions(id);

-- fk constraint: imported_files imported_files_uploaded_by_fkey

ALTER TABLE ONLY public.imported_files
    ADD CONSTRAINT imported_files_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES public.users(id);

-- fk constraint: integration_settings integration_settings_branch_id_fkey

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT integration_settings_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: integration_settings integration_settings_created_by_fkey

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT integration_settings_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);

-- fk constraint: integration_settings integration_settings_updated_by_fkey

ALTER TABLE ONLY public.integration_settings
    ADD CONSTRAINT integration_settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES public.users(id);

-- fk constraint: job_cards job_cards_branch_id_fkey

ALTER TABLE ONLY public.job_cards
    ADD CONSTRAINT job_cards_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: job_cards job_cards_created_by_fkey

ALTER TABLE ONLY public.job_cards
    ADD CONSTRAINT job_cards_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.users(id);

-- fk constraint: job_cards job_cards_customer_id_fkey

ALTER TABLE ONLY public.job_cards
    ADD CONSTRAINT job_cards_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id);

-- fk constraint: job_queue job_queue_bay_id_fkey

ALTER TABLE ONLY public.job_queue
    ADD CONSTRAINT job_queue_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: job_queue job_queue_job_card_id_fkey

ALTER TABLE ONLY public.job_queue
    ADD CONSTRAINT job_queue_job_card_id_fkey FOREIGN KEY (job_card_id) REFERENCES public.job_cards(id);

-- fk constraint: job_queue job_queue_worker_id_fkey

ALTER TABLE ONLY public.job_queue
    ADD CONSTRAINT job_queue_worker_id_fkey FOREIGN KEY (worker_id) REFERENCES public.users(id);

-- fk constraint: leave_requests leave_requests_decided_by_fkey

ALTER TABLE ONLY public.leave_requests
    ADD CONSTRAINT leave_requests_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES public.users(id);

-- fk constraint: leave_requests leave_requests_worker_id_fkey

ALTER TABLE ONLY public.leave_requests
    ADD CONSTRAINT leave_requests_worker_id_fkey FOREIGN KEY (worker_id) REFERENCES public.users(id);

-- fk constraint: notifications notifications_customer_id_fkey

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id);

-- fk constraint: parts_master parts_master_source_file_id_fkey

ALTER TABLE ONLY public.parts_master
    ADD CONSTRAINT parts_master_source_file_id_fkey FOREIGN KEY (source_file_id) REFERENCES public.imported_files(id) ON DELETE CASCADE;

-- fk constraint: recording_sessions recording_sessions_customer_id_fkey

ALTER TABLE ONLY public.recording_sessions
    ADD CONSTRAINT recording_sessions_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id);

-- fk constraint: recording_sessions recording_sessions_job_card_id_fkey

ALTER TABLE ONLY public.recording_sessions
    ADD CONSTRAINT recording_sessions_job_card_id_fkey FOREIGN KEY (job_card_id) REFERENCES public.job_cards(id);

-- fk constraint: recording_sessions recording_sessions_service_session_id_fkey

ALTER TABLE ONLY public.recording_sessions
    ADD CONSTRAINT recording_sessions_service_session_id_fkey FOREIGN KEY (service_session_id) REFERENCES public.service_sessions(id) ON DELETE CASCADE;

-- fk constraint: recording_sessions recording_sessions_worker_id_fkey

ALTER TABLE ONLY public.recording_sessions
    ADD CONSTRAINT recording_sessions_worker_id_fkey FOREIGN KEY (worker_id) REFERENCES public.users(id);

-- fk constraint: service_sessions service_sessions_bay_id_fkey

ALTER TABLE ONLY public.service_sessions
    ADD CONSTRAINT service_sessions_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: service_sessions service_sessions_customer_id_fkey

ALTER TABLE ONLY public.service_sessions
    ADD CONSTRAINT service_sessions_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.users(id);

-- fk constraint: service_sessions service_sessions_job_card_id_fkey

ALTER TABLE ONLY public.service_sessions
    ADD CONSTRAINT service_sessions_job_card_id_fkey FOREIGN KEY (job_card_id) REFERENCES public.job_cards(id);

-- fk constraint: service_sessions service_sessions_worker_id_fkey

ALTER TABLE ONLY public.service_sessions
    ADD CONSTRAINT service_sessions_worker_id_fkey FOREIGN KEY (worker_id) REFERENCES public.users(id);

-- fk constraint: test_drive_points test_drive_points_session_id_fkey

ALTER TABLE ONLY public.test_drive_points
    ADD CONSTRAINT test_drive_points_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.test_drive_sessions(id) ON DELETE CASCADE;

-- fk constraint: test_drive_sessions test_drive_sessions_assigned_by_admin_id_fkey

ALTER TABLE ONLY public.test_drive_sessions
    ADD CONSTRAINT test_drive_sessions_assigned_by_admin_id_fkey FOREIGN KEY (assigned_by_admin_id) REFERENCES public.users(id);

-- fk constraint: test_drive_sessions test_drive_sessions_branch_id_fkey

ALTER TABLE ONLY public.test_drive_sessions
    ADD CONSTRAINT test_drive_sessions_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: test_drive_sessions test_drive_sessions_job_card_id_fkey

ALTER TABLE ONLY public.test_drive_sessions
    ADD CONSTRAINT test_drive_sessions_job_card_id_fkey FOREIGN KEY (job_card_id) REFERENCES public.job_cards(id);

-- fk constraint: test_drive_sessions test_drive_sessions_service_session_id_fkey

ALTER TABLE ONLY public.test_drive_sessions
    ADD CONSTRAINT test_drive_sessions_service_session_id_fkey FOREIGN KEY (service_session_id) REFERENCES public.service_sessions(id);

-- fk constraint: test_drive_sessions test_drive_sessions_worker_id_fkey

ALTER TABLE ONLY public.test_drive_sessions
    ADD CONSTRAINT test_drive_sessions_worker_id_fkey FOREIGN KEY (worker_id) REFERENCES public.users(id);

-- fk constraint: test_drive_stops test_drive_stops_session_id_fkey

ALTER TABLE ONLY public.test_drive_stops
    ADD CONSTRAINT test_drive_stops_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.test_drive_sessions(id) ON DELETE CASCADE;

-- fk constraint: timer_devices timer_devices_bay_id_fkey

ALTER TABLE ONLY public.timer_devices
    ADD CONSTRAINT timer_devices_bay_id_fkey FOREIGN KEY (bay_id) REFERENCES public.bays(id);

-- fk constraint: unit_conversion_settings unit_conversion_settings_changed_by_fkey

ALTER TABLE ONLY public.unit_conversion_settings
    ADD CONSTRAINT unit_conversion_settings_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES public.users(id);

-- fk constraint: users users_branch_id_fkey

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: vehicle_intake_entries vehicle_intake_entries_branch_id_fkey

ALTER TABLE ONLY public.vehicle_intake_entries
    ADD CONSTRAINT vehicle_intake_entries_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- fk constraint: vehicle_intake_entries vehicle_intake_entries_worker_id_fkey

ALTER TABLE ONLY public.vehicle_intake_entries
    ADD CONSTRAINT vehicle_intake_entries_worker_id_fkey FOREIGN KEY (worker_id) REFERENCES public.users(id);

-- fk constraint: vehicle_intake_events vehicle_intake_events_intake_entry_id_fkey

ALTER TABLE ONLY public.vehicle_intake_events
    ADD CONSTRAINT vehicle_intake_events_intake_entry_id_fkey FOREIGN KEY (intake_entry_id) REFERENCES public.vehicle_intake_entries(id);

-- fk constraint: vehicle_intake_media vehicle_intake_media_intake_entry_id_fkey

ALTER TABLE ONLY public.vehicle_intake_media
    ADD CONSTRAINT vehicle_intake_media_intake_entry_id_fkey FOREIGN KEY (intake_entry_id) REFERENCES public.vehicle_intake_entries(id);

-- fk constraint: worker_transition_delay_reasons worker_transition_delay_reasons_branch_id_fkey

ALTER TABLE ONLY public.worker_transition_delay_reasons
    ADD CONSTRAINT worker_transition_delay_reasons_branch_id_fkey FOREIGN KEY (branch_id) REFERENCES public.branches(id);

-- ════════════════════════════════════════════════════════════════════
--  SECURITY — keep these tables away from Supabase's public Data API.
--  Supabase exposes the public schema over its REST/GraphQL API to anyone with
--  the project's public (anon) key. The backend connects as the table owner
--  (postgres), which RLS does not restrict, so locking the API roles out
--  costs the app nothing. Same statements as lock_tables.sql (re-runnable).
-- ════════════════════════════════════════════════════════════════════
DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t.tablename);
  END LOOP;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM anon, authenticated;
    REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES    FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated;
  END IF;
END $$;

-- Tables the backend adds in later versions get RLS automatically.
CREATE OR REPLACE FUNCTION public.bw_rls_auto_enable() RETURNS event_trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE cmd record;
BEGIN
  FOR cmd IN SELECT * FROM pg_event_trigger_ddl_commands()
             WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
               AND object_type IN ('table', 'partitioned table')
               AND schema_name = 'public'
  LOOP
    EXECUTE format('ALTER TABLE IF EXISTS %s ENABLE ROW LEVEL SECURITY', cmd.object_identity);
  END LOOP;
END $$;

DO $$
BEGIN
  DROP EVENT TRIGGER IF EXISTS bw_ensure_rls;
  CREATE EVENT TRIGGER bw_ensure_rls ON ddl_command_end
    WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
    EXECUTE FUNCTION public.bw_rls_auto_enable();
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'Could not install the RLS event trigger (no privilege). After a backend upgrade that adds tables, run database/supabase/lock_tables.sql again.';
END $$;

COMMIT;
