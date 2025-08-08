# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[7.0].define(version: 2025_08_08_030828) do
  create_table "accounting_check_vouchers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.date "date_voucher"
    t.string "voucher"
    t.string "payable_type", null: false
    t.bigint "payable_id", null: false
    t.decimal "amount", precision: 15, scale: 2
    t.text "particulars"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["payable_type", "payable_id"], name: "index_accounting_check_vouchers_on_payable"
  end

  create_table "accounting_journal_entries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "journable_type", null: false
    t.bigint "journable_id", null: false
    t.bigint "journal_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["journable_type", "journable_id"], name: "index_accounting_journal_entries_on_journable"
    t.index ["journal_id"], name: "index_accounting_journal_entries_on_journal_id"
  end

  create_table "accounting_vouchers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.date "date_voucher"
    t.string "voucher"
    t.string "payable_type", null: false
    t.bigint "payable_id", null: false
    t.bigint "treasury_account_id"
    t.decimal "amount", precision: 15, scale: 2
    t.text "particulars"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0
    t.boolean "claimable", default: false
    t.integer "audit", default: 0
    t.integer "audited_by"
    t.date "post_date"
    t.integer "approved_by"
    t.integer "certified_by"
    t.string "type"
    t.integer "payout_status", default: 0
    t.bigint "request_id"
    t.bigint "employee_id"
    t.string "code"
    t.bigint "branch_id"
    t.integer "product_category", default: 2
    t.string "treasury_account_type"
    t.index ["branch_id"], name: "index_accounting_vouchers_on_branch_id"
    t.index ["employee_id"], name: "index_accounting_vouchers_on_employee_id"
    t.index ["payable_type", "payable_id"], name: "index_accounting_vouchers_on_payable"
    t.index ["request_id"], name: "index_accounting_vouchers_on_request_id"
    t.index ["treasury_account_id"], name: "index_accounting_vouchers_on_treasury_account_id"
  end

  create_table "accounts_beginning_balances", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.decimal "debit", precision: 15, scale: 2
    t.decimal "credit", precision: 15, scale: 2
    t.integer "year"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_accounts_beginning_balances_on_account_id"
  end

  create_table "action_text_rich_texts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name", null: false
    t.text "body", size: :long
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_admin_comments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "namespace"
    t.text "body"
    t.string "resource_type"
    t.bigint "resource_id"
    t.string "author_type"
    t.bigint "author_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["author_type", "author_id"], name: "index_active_admin_comments_on_author"
    t.index ["namespace"], name: "index_active_admin_comments_on_namespace"
    t.index ["resource_type", "resource_id"], name: "index_active_admin_comments_on_resource"
  end

  create_table "active_storage_attachments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "actuarial_reserve_batches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "actuarial_reserve_id"
    t.string "batchable_type"
    t.bigint "batchable_id"
    t.integer "term"
    t.decimal "rate", precision: 5, scale: 2
    t.decimal "coverage_less_ri", precision: 10, scale: 2
    t.decimal "prem_less_ri", precision: 10, scale: 2
    t.integer "duration"
    t.integer "first_term"
    t.integer "second_term"
    t.integer "third_term"
    t.decimal "unearned_prem", precision: 10, scale: 2
    t.decimal "first_adv_prem", precision: 10, scale: 2
    t.decimal "second_adv_prem", precision: 10, scale: 2
    t.decimal "reserve_amt", precision: 10, scale: 2
    t.decimal "cov_less_ret", precision: 10, scale: 2
    t.decimal "prem_less_ret", precision: 10, scale: 2
    t.decimal "unearned_pr", precision: 10, scale: 2
    t.decimal "first_adv_pr", precision: 10, scale: 2
    t.decimal "second_adv_pr", precision: 10, scale: 2
    t.decimal "reserve_ret_amt", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["actuarial_reserve_id"], name: "index_actuarial_reserve_batches_on_actuarial_reserve_id"
    t.index ["batchable_type", "batchable_id"], name: "index_actuarial_reserve_batches_on_batchable"
  end

  create_table "actuarial_reserves", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.date "first_term"
    t.date "second_term"
    t.date "third_term"
    t.decimal "total_unearned_prem", precision: 10, scale: 2
    t.decimal "total_first_advance_prem", precision: 10, scale: 2
    t.decimal "total_second_advance_prem", precision: 10, scale: 2
    t.decimal "total_reserve", precision: 10, scale: 2
    t.decimal "total_unearned_pr", precision: 10, scale: 2
    t.decimal "total_first_advance_pr", precision: 10, scale: 2
    t.decimal "total_second_advance_pr", precision: 10, scale: 2
    t.decimal "total_reserve_ret", precision: 10, scale: 2
    t.bigint "plan_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["plan_id"], name: "index_actuarial_reserves_on_plan_id"
  end

  create_table "adjusted_coverages", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "coverageable_type", null: false
    t.bigint "coverageable_id", null: false
    t.decimal "adjusted_coverage", precision: 10, scale: 2
    t.decimal "adjusted_premium", precision: 10, scale: 2
    t.decimal "substandard_rate", precision: 10, scale: 2
    t.decimal "underpayment", precision: 10, scale: 2
    t.decimal "total_rate", precision: 10, scale: 2
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["coverageable_type", "coverageable_id"], name: "index_adjusted_coverages_on_coverageable"
  end

  create_table "admin_users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_admin_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_admin_users_on_reset_password_token", unique: true
  end

  create_table "agent_groups", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "agent_positions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.boolean "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "agents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.date "birthdate"
    t.string "mobile_number"
    t.bigint "agent_group_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
    t.string "full_name"
    t.bigint "csa_id"
    t.index ["agent_group_id"], name: "index_agents_on_agent_group_id"
    t.index ["csa_id"], name: "index_agents_on_csa_id"
  end

  create_table "agreement_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "agreement_id"
    t.bigint "plan_id"
    t.bigint "option_id"
    t.string "name"
    t.text "description"
    t.decimal "min_age", precision: 10, scale: 3
    t.decimal "max_age", precision: 10, scale: 3
    t.integer "insured_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "exit_age", precision: 10, scale: 3
    t.boolean "with_dependent", default: false
    t.integer "batches_count"
    t.integer "principal_id"
    t.bigint "relationship_id"
    t.boolean "fixed_premium"
    t.index ["agreement_id"], name: "index_agreement_benefits_on_agreement_id"
    t.index ["option_id"], name: "index_agreement_benefits_on_option_id"
    t.index ["plan_id"], name: "index_agreement_benefits_on_plan_id"
    t.index ["relationship_id"], name: "index_agreement_benefits_on_relationship_id"
  end

  create_table "agreement_proposals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "agreement_id"
    t.bigint "group_proposal_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agreement_id"], name: "index_agreement_proposals_on_agreement_id"
    t.index ["group_proposal_id"], name: "index_agreement_proposals_on_group_proposal_id"
  end

  create_table "agreement_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id"
    t.bigint "plan_id"
    t.bigint "user_id"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cooperative_id"], name: "index_agreement_requests_on_cooperative_id"
    t.index ["plan_id"], name: "index_agreement_requests_on_plan_id"
    t.index ["user_id"], name: "index_agreement_requests_on_user_id"
  end

  create_table "agreements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "plan_id"
    t.bigint "cooperative_id"
    t.bigint "agent_id"
    t.string "moa_no"
    t.integer "contestability"
    t.decimal "nel", precision: 12, scale: 2, default: "25000.0"
    t.decimal "nml", precision: 12, scale: 2
    t.string "anniversary_type"
    t.boolean "transferred"
    t.date "transferred_date"
    t.string "previous_provider"
    t.string "comm_type"
    t.boolean "claims_fund"
    t.decimal "entry_age_from", precision: 5, scale: 2
    t.decimal "entry_age_to", precision: 5, scale: 2
    t.decimal "exit_age", precision: 5, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "description"
    t.decimal "coop_sf", precision: 10, scale: 2
    t.decimal "agent_sf", precision: 10, scale: 2
    t.integer "minimum_participation"
    t.decimal "claims_fund_amount", precision: 10, scale: 2
    t.boolean "reconsiderable", default: false
    t.boolean "unusable", default: false
    t.integer "minimum_term", default: 0
    t.decimal "minimum_premium", precision: 10, scale: 2, default: "0.0"
    t.boolean "with_markup", default: false
    t.text "masterlists", size: :long, collation: "utf8mb4_bin"
    t.string "benefit_provision"
    t.boolean "grace_period", default: false
    t.bigint "team_id"
    t.bigint "creator_id"
    t.bigint "editor_id"
    t.string "moa_name"
    t.string "remit_type"
    t.boolean "annualize", default: false
    t.boolean "special_case", default: false
    t.boolean "deleted", default: false
    t.index ["agent_id"], name: "index_agreements_on_agent_id"
    t.index ["cooperative_id"], name: "index_agreements_on_cooperative_id"
    t.index ["creator_id"], name: "index_agreements_on_creator_id"
    t.index ["editor_id"], name: "index_agreements_on_editor_id"
    t.index ["plan_id"], name: "index_agreements_on_plan_id"
    t.index ["team_id"], name: "index_agreements_on_team_id"
    t.check_constraint "json_valid(`masterlists`)", name: "agreements_chk_1"
  end

  create_table "agreements_coop_members", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "coop_member_id", null: false
    t.bigint "agreement_id", null: false
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "expiry"
    t.date "effectivity"
    t.index ["agreement_id"], name: "index_agreements_coop_members_on_agreement_id"
    t.index ["coop_member_id"], name: "index_agreements_coop_members_on_coop_member_id"
  end

  create_table "anniv_types", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "anniversaries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.date "anniversary_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "agreement_id", null: false
    t.index ["agreement_id"], name: "index_anniversaries_on_agreement_id"
  end

  create_table "authority_levels", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.decimal "maxAmount", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "entry_type"
  end

  create_table "banks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "batch_beneficiaries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_id", null: false
    t.bigint "member_dependent_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["batch_id"], name: "index_batch_beneficiaries_on_batch_id"
    t.index ["member_dependent_id"], name: "index_batch_beneficiaries_on_member_dependent_id"
  end

  create_table "batch_dependents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "member_dependent_id", null: false
    t.decimal "premium", precision: 10, scale: 2
    t.decimal "coop_sf_amount", precision: 10, scale: 2
    t.decimal "agent_sf_amount", precision: 10, scale: 2
    t.bigint "agreement_benefit_id", null: false
    t.boolean "valid_health_dec", default: false
    t.integer "insurance_status", default: 5
    t.bigint "invoice_id"
    t.index ["agreement_benefit_id"], name: "index_batch_dependents_on_agreement_benefit_id"
    t.index ["batch_id"], name: "index_batch_dependents_on_batch_id"
    t.index ["invoice_id"], name: "index_batch_dependents_on_invoice_id"
    t.index ["member_dependent_id"], name: "index_batch_dependents_on_member_dependent_id"
  end

  create_table "batch_group_remits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_id", null: false
    t.bigint "group_remit_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["batch_id"], name: "index_batch_group_remits_on_batch_id"
    t.index ["group_remit_id"], name: "index_batch_group_remits_on_group_remit_id"
  end

  create_table "batch_health_decs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "answer"
    t.string "answerable_type", null: false
    t.bigint "answerable_id", null: false
    t.string "healthdecable_type", null: false
    t.bigint "healthdecable_id", null: false
    t.index ["answerable_type", "answerable_id"], name: "index_batch_health_decs_on_answerable"
    t.index ["healthdecable_type", "healthdecable_id"], name: "index_batch_health_decs_on_healthdecable"
  end

  create_table "batch_remarks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.text "remark"
    t.integer "status"
    t.string "user_type"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "remarkable_type", null: false
    t.bigint "remarkable_id", null: false
    t.index ["remarkable_type", "remarkable_id"], name: "index_batch_remarks_on_remarkable"
    t.index ["user_type", "user_id"], name: "index_batch_remarks_on_user"
  end

  create_table "batches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.date "effectivity_date"
    t.date "expiry_date"
    t.boolean "active"
    t.decimal "coop_sf_amount", precision: 10, scale: 2
    t.decimal "agent_sf_amount", precision: 10, scale: 2
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "premium", precision: 10, scale: 2
    t.integer "age"
    t.integer "insurance_status", default: 5
    t.bigint "coop_member_id", null: false
    t.boolean "transferred"
    t.bigint "agreement_benefit_id"
    t.boolean "valid_health_dec", default: false
    t.boolean "below_nel", default: false
    t.integer "duration"
    t.integer "residency"
    t.date "previous_effectivity_date"
    t.date "previous_expiry_date"
    t.boolean "for_md", default: false
    t.string "first_name"
    t.string "middle_name"
    t.string "last_name"
    t.string "civil_status"
    t.date "birthdate"
    t.integer "terms"
    t.decimal "system_premium", precision: 10, scale: 2, default: "0.0"
    t.integer "payment_category", default: 0
    t.bigint "invoice_id"
    t.string "creator_type"
    t.bigint "creator_id"
    t.string "editor_type"
    t.bigint "editor_id"
    t.string "reference_no"
    t.index ["agreement_benefit_id"], name: "index_batches_on_agreement_benefit_id"
    t.index ["coop_member_id"], name: "index_batches_on_coop_member_id"
    t.index ["creator_type", "creator_id"], name: "index_batches_on_creator"
    t.index ["editor_type", "editor_id"], name: "index_batches_on_editor"
    t.index ["invoice_id"], name: "index_batches_on_invoice_id"
  end

  create_table "benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "acronym"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "benefit_type"
    t.boolean "hib"
    t.bigint "claim_type_id"
    t.index ["claim_type_id"], name: "index_benefits_on_claim_type_id"
  end

  create_table "branches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "code"
    t.string "name"
    t.string "branch_code"
    t.string "approver"
    t.string "position"
    t.string "initials"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "territory_id"
    t.bigint "geo_region_id"
    t.bigint "geo_province_id"
    t.bigint "geo_municipality_id"
    t.bigint "geo_barangay_id"
    t.string "street"
    t.string "tel_no"
    t.string "tin"
    t.index ["geo_barangay_id"], name: "index_branches_on_geo_barangay_id"
    t.index ["geo_municipality_id"], name: "index_branches_on_geo_municipality_id"
    t.index ["geo_province_id"], name: "index_branches_on_geo_province_id"
    t.index ["geo_region_id"], name: "index_branches_on_geo_region_id"
    t.index ["territory_id"], name: "index_branches_on_territory_id"
  end

  create_table "causes", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "cf_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id"
    t.decimal "amount", precision: 18, scale: 2
    t.decimal "amount_limit", precision: 18, scale: 2
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
    t.integer "id_code"
    t.index ["cooperative_id"], name: "index_cf_accounts_on_cooperative_id"
  end

  create_table "cf_availments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id", null: false
    t.bigint "cf_account_id", null: false
    t.bigint "user_id", null: false
    t.date "transaction_date"
    t.decimal "amount", precision: 18, scale: 2
    t.string "description"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cf_account_id"], name: "index_cf_availments_on_cf_account_id"
    t.index ["process_claim_id"], name: "index_cf_availments_on_process_claim_id"
    t.index ["user_id"], name: "index_cf_availments_on_user_id"
  end

  create_table "cf_ledgers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "ledgerable_type", null: false
    t.bigint "ledgerable_id", null: false
    t.bigint "cf_account_id"
    t.integer "entry_type"
    t.decimal "amount", precision: 18, scale: 2
    t.datetime "transaction_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cf_account_id"], name: "index_cf_ledgers_on_cf_account_id"
    t.index ["ledgerable_type", "ledgerable_id"], name: "index_cf_ledgers_on_ledgerable"
  end

  create_table "cf_replenishes", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cf_account_id"
    t.bigint "user_id"
    t.date "transaction_date"
    t.decimal "amount", precision: 18, scale: 2
    t.string "description"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "orno"
    t.date "ordate"
    t.index ["cf_account_id"], name: "index_cf_replenishes_on_cf_account_id"
    t.index ["user_id"], name: "index_cf_replenishes_on_user_id"
  end

  create_table "check_voucher_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "requestable_type", null: false
    t.bigint "requestable_id", null: false
    t.decimal "amount", precision: 10, scale: 2
    t.integer "status"
    t.string "analyst"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "payment_type"
    t.integer "payout_type"
    t.integer "bank_id"
    t.index ["requestable_type", "requestable_id"], name: "index_check_voucher_requests_on_requestable"
  end

  create_table "claim_approvers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id"
    t.bigint "authority_level_id"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "approver_type"
    t.index ["authority_level_id"], name: "index_claim_approvers_on_authority_level_id"
    t.index ["process_claim_id"], name: "index_claim_approvers_on_process_claim_id"
    t.index ["user_id"], name: "index_claim_approvers_on_user_id"
  end

  create_table "claim_attachments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id", null: false
    t.bigint "claim_type_document_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claim_type_document_id"], name: "index_claim_attachments_on_claim_type_document_id"
    t.index ["process_claim_id"], name: "index_claim_attachments_on_process_claim_id"
  end

  create_table "claim_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id"
    t.bigint "benefit_id"
    t.decimal "amount", precision: 12, scale: 2
    t.string "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_claim_benefits_on_benefit_id"
    t.index ["process_claim_id"], name: "index_claim_benefits_on_process_claim_id"
  end

  create_table "claim_causes", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.text "acd"
    t.text "ucd"
    t.text "osccd"
    t.text "icd"
    t.bigint "process_claim_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "postmortem"
    t.text "cause_of_incident"
    t.index ["process_claim_id"], name: "index_claim_causes_on_process_claim_id"
  end

  create_table "claim_confinements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id"
    t.date "date_admit"
    t.date "date_discharge"
    t.decimal "terms", precision: 6, scale: 2
    t.decimal "amount", precision: 12, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["process_claim_id"], name: "index_claim_confinements_on_process_claim_id"
  end

  create_table "claim_coverage_reinsurances", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "claim_reinsurance_id"
    t.bigint "claim_coverage_id"
    t.bigint "reinsurer_id"
    t.decimal "amount", precision: 18, scale: 2
    t.decimal "ri_reported", precision: 18, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status"
    t.string "reported"
    t.string "recovered"
    t.index ["claim_coverage_id"], name: "index_claim_coverage_reinsurances_on_claim_coverage_id"
    t.index ["claim_reinsurance_id"], name: "index_claim_coverage_reinsurances_on_claim_reinsurance_id"
    t.index ["reinsurer_id"], name: "index_claim_coverage_reinsurances_on_reinsurer_id"
  end

  create_table "claim_coverages", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "orno"
    t.date "or_date"
    t.string "bsno"
    t.date "bs_date"
    t.date "effectivity"
    t.date "expiry"
    t.decimal "amount", precision: 18, scale: 2
    t.decimal "amount_cover", precision: 18, scale: 2
    t.string "coverage_type"
    t.string "status"
    t.bigint "process_claim_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.string "ifrs_code"
    t.index ["batch_id"], name: "index_claim_coverages_on_batch_id"
    t.index ["process_claim_id"], name: "index_claim_coverages_on_process_claim_id"
  end

  create_table "claim_distributions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id"
    t.string "name"
    t.string "relationship"
    t.decimal "amount", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "coop_bank_id"
    t.index ["coop_bank_id"], name: "index_claim_distributions_on_coop_bank_id"
    t.index ["process_claim_id"], name: "index_claim_distributions_on_process_claim_id"
  end

  create_table "claim_document_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id"
    t.bigint "claim_type_document_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claim_type_document_id"], name: "index_claim_document_requests_on_claim_type_document_id"
    t.index ["process_claim_id"], name: "index_claim_document_requests_on_process_claim_id"
  end

  create_table "claim_documents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "claim_payments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "beneficiary"
    t.decimal "amount", precision: 15, scale: 2
    t.bigint "process_claim_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["process_claim_id"], name: "index_claim_payments_on_process_claim_id"
  end

  create_table "claim_reinsurances", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.date "date_request"
    t.integer "recover"
    t.index ["process_claim_id"], name: "index_claim_reinsurances_on_process_claim_id"
    t.index ["user_id"], name: "index_claim_reinsurances_on_user_id"
  end

  create_table "claim_remarks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id", null: false
    t.bigint "user_id", null: false
    t.integer "status"
    t.text "remark"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "coop"
    t.boolean "read"
    t.boolean "pin"
    t.boolean "removed"
    t.index ["process_claim_id"], name: "index_claim_remarks_on_process_claim_id"
    t.index ["user_id"], name: "index_claim_remarks_on_user_id"
  end

  create_table "claim_request_for_payments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_claim_id", null: false
    t.decimal "amount", precision: 15, scale: 2
    t.integer "status", default: 0
    t.string "analyst"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "description"
    t.index ["process_claim_id"], name: "index_claim_request_for_payments_on_process_claim_id"
  end

  create_table "claim_retrievals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "claim_type_agreements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "agreement_id"
    t.bigint "claim_type_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agreement_id"], name: "index_claim_type_agreements_on_agreement_id"
    t.index ["claim_type_id"], name: "index_claim_type_agreements_on_claim_type_id"
  end

  create_table "claim_type_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "claim_type_id"
    t.bigint "benefit_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_claim_type_benefits_on_benefit_id"
    t.index ["claim_type_id"], name: "index_claim_type_benefits_on_claim_type_id"
  end

  create_table "claim_type_documents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "claim_type_id"
    t.boolean "required"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.bigint "claim_document_id"
    t.index ["claim_document_id"], name: "index_claim_type_documents_on_claim_document_id"
    t.index ["claim_type_id"], name: "index_claim_type_documents_on_claim_type_id"
  end

  create_table "claim_type_natures", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "claim_types", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "contestabilities", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "min_age"
    t.integer "max_age"
    t.string "member_type"
    t.decimal "period", precision: 6, scale: 2
    t.string "period_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "coop_banks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.string "branch"
    t.string "account_number"
    t.bigint "bank_id"
    t.index ["bank_id"], name: "index_coop_banks_on_bank_id"
    t.index ["cooperative_id"], name: "index_coop_banks_on_cooperative_id"
  end

  create_table "coop_branches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "contact_details"
    t.bigint "cooperative_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "description"
    t.string "street"
    t.string "email"
    t.string "branch_head"
    t.bigint "geo_region_id"
    t.bigint "geo_province_id"
    t.bigint "geo_municipality_id"
    t.bigint "geo_barangay_id"
    t.string "old_code"
    t.index ["cooperative_id"], name: "index_coop_branches_on_cooperative_id"
    t.index ["geo_barangay_id"], name: "index_coop_branches_on_geo_barangay_id"
    t.index ["geo_municipality_id"], name: "index_coop_branches_on_geo_municipality_id"
    t.index ["geo_province_id"], name: "index_coop_branches_on_geo_province_id"
    t.index ["geo_region_id"], name: "index_coop_branches_on_geo_region_id"
  end

  create_table "coop_input_statuses", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "group_remit_id", null: false
    t.bigint "coop_branch_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "cooperative_id"
    t.integer "status", default: 0, null: false
    t.index ["coop_branch_id"], name: "index_coop_input_statuses_on_coop_branch_id"
    t.index ["group_remit_id"], name: "index_coop_input_statuses_on_group_remit_id"
  end

  create_table "coop_member_beneficiaries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.string "suffix"
    t.date "birthdate"
    t.bigint "coop_member_id"
    t.string "relationship"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["coop_member_id"], name: "index_coop_member_beneficiaries_on_coop_member_id"
  end

  create_table "coop_member_dependents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.string "suffix"
    t.date "birthdate"
    t.bigint "coop_member_id", null: false
    t.string "relationship"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["coop_member_id"], name: "index_coop_member_dependents_on_coop_member_id"
  end

  create_table "coop_members", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id", null: false
    t.bigint "coop_branch_id"
    t.bigint "member_id", null: false
    t.date "membership_date"
    t.boolean "transferred", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "full_name"
    t.boolean "deceased", default: false
    t.string "old_mem_code"
    t.integer "created_by"
    t.string "creator_type"
    t.integer "updated_by"
    t.string "updator_type"
    t.integer "import_type"
    t.index ["coop_branch_id"], name: "index_coop_members_on_coop_branch_id"
    t.index ["cooperative_id"], name: "index_coop_members_on_cooperative_id"
    t.index ["member_id"], name: "index_coop_members_on_member_id"
  end

  create_table "coop_types", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "coop_users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.date "birthdate"
    t.string "mobile_number"
    t.string "designation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "cooperative_id", null: false
    t.bigint "coop_branch_id", null: false
    t.boolean "admin", default: false, null: false
    t.index ["coop_branch_id"], name: "index_coop_users_on_coop_branch_id"
    t.index ["cooperative_id"], name: "index_coop_users_on_cooperative_id"
  end

  create_table "cooperatives", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "contact_details"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "description"
    t.string "registration_number"
    t.string "tin_number"
    t.string "acronym"
    t.string "street"
    t.string "email"
    t.string "contact_number"
    t.bigint "geo_region_id"
    t.bigint "geo_province_id"
    t.bigint "geo_municipality_id"
    t.bigint "geo_barangay_id"
    t.bigint "coop_type_id"
    t.string "old_code"
    t.string "category"
    t.string "asset_size"
    t.string "contact_person"
    t.string "designation"
    t.bigint "branch_id"
    t.bigint "creator_id"
    t.string "tin"
    t.boolean "consolidated_remittance", default: false
    t.index ["branch_id"], name: "index_cooperatives_on_branch_id"
    t.index ["coop_type_id"], name: "index_cooperatives_on_coop_type_id"
    t.index ["creator_id"], name: "index_cooperatives_on_creator_id"
    t.index ["geo_barangay_id"], name: "index_cooperatives_on_geo_barangay_id"
    t.index ["geo_municipality_id"], name: "index_cooperatives_on_geo_municipality_id"
    t.index ["geo_province_id"], name: "index_cooperatives_on_geo_province_id"
    t.index ["geo_region_id"], name: "index_cooperatives_on_geo_region_id"
  end

  create_table "coverage_notifications", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "coverageable_type"
    t.bigint "coverageable_id"
    t.text "message"
    t.string "creator_type"
    t.bigint "creator_id"
    t.bigint "cooperative_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cooperative_id"], name: "index_coverage_notifications_on_cooperative_id"
    t.index ["coverageable_type", "coverageable_id"], name: "index_coverage_notifications_on_coverageable"
    t.index ["creator_type", "creator_id"], name: "index_coverage_notifications_on_creator"
  end

  create_table "debit_advice_receipts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "receipt"
    t.bigint "debit_advice_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["debit_advice_id"], name: "index_debit_advice_receipts_on_debit_advice_id"
  end

  create_table "demo_schedules", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "cooperative"
    t.string "name"
    t.string "contact_no"
    t.string "email"
    t.date "demo_date"
    t.integer "time_slot"
    t.text "remarks"
    t.integer "satus"
    t.integer "method"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "denied_agreements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id", null: false
    t.string "reason"
    t.bigint "plan_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cooperative_id"], name: "index_denied_agreements_on_cooperative_id"
    t.index ["plan_id"], name: "index_denied_agreements_on_plan_id"
  end

  create_table "denied_dependents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "age"
    t.string "reason"
    t.boolean "beneficiary"
    t.boolean "dependent"
    t.bigint "group_remit_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["batch_id"], name: "index_denied_dependents_on_batch_id"
    t.index ["group_remit_id"], name: "index_denied_dependents_on_group_remit_id"
  end

  create_table "denied_enrollees", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "reason"
    t.bigint "cooperative_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "first_name"
    t.string "middle_name"
    t.string "last_name"
    t.date "birthdate"
    t.integer "concern_type"
    t.index ["cooperative_id"], name: "index_denied_enrollees_on_cooperative_id"
  end

  create_table "denied_members", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "age"
    t.text "reason"
    t.bigint "group_remit_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "agreement_id"
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.index ["agreement_id"], name: "index_denied_members_on_agreement_id"
    t.index ["group_remit_id"], name: "index_denied_members_on_group_remit_id"
  end

  create_table "departments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "dependent_health_decs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_dependent_id", null: false
    t.text "answer"
    t.string "answerable_type", null: false
    t.bigint "answerable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["answerable_type", "answerable_id"], name: "index_dependent_health_decs_on_answerable"
    t.index ["batch_dependent_id"], name: "index_dependent_health_decs_on_batch_dependent_id"
  end

  create_table "dependent_remarks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_dependent_id", null: false
    t.text "remark"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "userable_type", null: false
    t.bigint "userable_id", null: false
    t.index ["batch_dependent_id"], name: "index_dependent_remarks_on_batch_dependent_id"
    t.index ["userable_type", "userable_id"], name: "index_dependent_remarks_on_userable"
  end

  create_table "deposits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "reference_receipt_id", null: false
    t.string "deposit_attachment"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reference_receipt_id"], name: "index_deposits_on_reference_receipt_id"
  end

  create_table "emp_agreements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "employee_id"
    t.bigint "agreement_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "active", default: true
    t.integer "category_type"
    t.bigint "team_id"
    t.index ["agreement_id"], name: "index_emp_agreements_on_agreement_id"
    t.index ["employee_id"], name: "index_emp_agreements_on_employee_id"
    t.index ["team_id"], name: "index_emp_agreements_on_team_id"
  end

  create_table "emp_approvers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "employee_id"
    t.bigint "approver_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["approver_id"], name: "index_emp_approvers_on_approver_id"
    t.index ["employee_id"], name: "index_emp_approvers_on_employee_id"
  end

  create_table "employee_teams", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "employee_id"
    t.bigint "team_id"
    t.boolean "head"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["employee_id"], name: "index_employee_teams_on_employee_id"
    t.index ["team_id"], name: "index_employee_teams_on_team_id"
  end

  create_table "employees", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.date "birthdate"
    t.string "employee_number"
    t.string "mobile_number"
    t.string "designation"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "department_id"
    t.string "report"
    t.bigint "branch_id"
    t.string "code"
    t.index ["branch_id"], name: "index_employees_on_branch_id"
    t.index ["department_id"], name: "index_employees_on_department_id"
  end

  create_table "fiscal_years", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.date "start_date"
    t.date "end_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "general_ledgers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "ledgerable_type", null: false
    t.bigint "ledgerable_id", null: false
    t.text "description"
    t.integer "ledger_type"
    t.decimal "amount", precision: 15, scale: 2, default: "0.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "transaction_date"
    t.bigint "sub_account_id"
    t.string "code"
    t.string "accountable_type", null: false
    t.bigint "accountable_id", null: false
    t.index ["accountable_type", "accountable_id"], name: "index_general_ledgers_on_accountable"
    t.index ["ledgerable_type", "ledgerable_id"], name: "index_general_ledgers_on_ledgerable"
    t.index ["sub_account_id"], name: "index_general_ledgers_on_sub_account_id"
  end

  create_table "geo_barangays", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.bigint "geo_region_id"
    t.bigint "geo_province_id"
    t.bigint "geo_municipality_id"
    t.string "psgc_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["geo_municipality_id"], name: "index_geo_barangays_on_geo_municipality_id"
    t.index ["geo_province_id"], name: "index_geo_barangays_on_geo_province_id"
    t.index ["geo_region_id"], name: "index_geo_barangays_on_geo_region_id"
  end

  create_table "geo_municipalities", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.bigint "geo_region_id"
    t.bigint "geo_province_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["geo_province_id"], name: "index_geo_municipalities_on_geo_province_id"
    t.index ["geo_region_id"], name: "index_geo_municipalities_on_geo_region_id"
  end

  create_table "geo_provinces", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.bigint "geo_region_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["geo_region_id"], name: "index_geo_provinces_on_geo_region_id"
  end

  create_table "geo_regions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "branch_id"
    t.index ["branch_id"], name: "index_geo_regions_on_branch_id"
  end

  create_table "group_proposals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id"
    t.bigint "plan_id"
    t.bigint "plan_unit_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "anniversary_type"
    t.string "creator_type"
    t.bigint "creator_id"
    t.index ["cooperative_id"], name: "index_group_proposals_on_cooperative_id"
    t.index ["creator_type", "creator_id"], name: "index_group_proposals_on_creator"
    t.index ["plan_id"], name: "index_group_proposals_on_plan_id"
    t.index ["plan_unit_id"], name: "index_group_proposals_on_plan_unit_id"
  end

  create_table "group_remits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.bigint "agreement_id", null: false
    t.integer "anniversary_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "effectivity_date"
    t.date "expiry_date"
    t.integer "terms"
    t.integer "status", default: 0
    t.decimal "gross_premium", precision: 10, scale: 2
    t.decimal "net_premium", precision: 10, scale: 2
    t.decimal "coop_commission", precision: 10, scale: 2
    t.decimal "agent_commission", precision: 10, scale: 2
    t.string "type"
    t.integer "batch_remit_id"
    t.date "date_submitted"
    t.string "official_receipt"
    t.boolean "mis_entry", default: false
    t.decimal "refund_amount", precision: 15, scale: 2
    t.boolean "refunded", default: false
    t.integer "refund_status", default: 0
    t.integer "mis_user"
    t.bigint "coop_branch_id"
    t.date "or_date"
    t.decimal "approved_premium", precision: 15, scale: 2
    t.boolean "is_old_process", default: true
    t.bigint "creator_id"
    t.index ["agreement_id"], name: "index_group_remits_on_agreement_id"
    t.index ["anniversary_id"], name: "index_group_remits_on_anniversary_id"
    t.index ["coop_branch_id"], name: "index_group_remits_on_coop_branch_id"
    t.index ["creator_id"], name: "index_group_remits_on_creator_id"
    t.index ["official_receipt", "or_date"], name: "idx_gr_receipt_date"
  end

  create_table "gyrt_loadings", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.decimal "rate", precision: 5, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "gyrt_proposals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id"
    t.decimal "ave_age", precision: 10, scale: 3
    t.decimal "member_count", precision: 10
    t.integer "age_range"
    t.decimal "coop_comm", precision: 10, scale: 3
    t.decimal "agent_comm", precision: 10, scale: 3
    t.decimal "total_prem", precision: 10, scale: 3
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cooperative_id"], name: "index_gyrt_proposals_on_cooperative_id"
  end

  create_table "gyrt_rate_multipliers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "benefit_id"
    t.integer "min_count"
    t.integer "max_count"
    t.decimal "rate", precision: 6, scale: 3
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_gyrt_rate_multipliers_on_benefit_id"
  end

  create_table "gyrt_rates", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "benefit_id"
    t.integer "age"
    t.decimal "rate", precision: 10, scale: 6
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_gyrt_rates_on_benefit_id"
  end

  create_table "health_dec_questions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.text "question_1"
    t.text "question_2"
    t.text "question_3"
    t.text "question_3_desc"
    t.text "question_4"
    t.text "question_4_desc"
    t.text "question_5_a"
    t.text "question_5_a_desc"
    t.text "question_5_b"
    t.text "question_5_b_desc"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "health_dec_subquestions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "health_dec_id", null: false
    t.text "question"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["health_dec_id"], name: "index_health_dec_subquestions_on_health_dec_id"
  end

  create_table "health_decs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.text "question"
    t.boolean "active"
    t.boolean "with_details"
    t.boolean "valid_answer"
    t.integer "question_sort"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "hib_rates", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "min_age"
    t.integer "max_age"
    t.decimal "natural_rate", precision: 10, scale: 4
    t.decimal "accident_rate", precision: 10, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "insured_types", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "invoice_receipts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "invoice_id", null: false
    t.bigint "payment_receipt_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_id"], name: "index_invoice_receipts_on_invoice_id"
    t.index ["payment_receipt_id"], name: "index_invoice_receipts_on_payment_receipt_id"
  end

  create_table "invoice_request_trackers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "trackable_type", null: false
    t.bigint "trackable_id", null: false
    t.bigint "invoice_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoice_id"], name: "index_invoice_request_trackers_on_invoice_id"
    t.index ["trackable_type", "trackable_id"], name: "index_invoice_request_trackers_on_trackable"
  end

  create_table "journal_voucher_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "requestable_type", null: false
    t.bigint "requestable_id", null: false
    t.decimal "amount", precision: 10
    t.integer "status"
    t.integer "request_type"
    t.text "particulars"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["requestable_type", "requestable_id"], name: "index_journal_voucher_requests_on_requestable"
  end

  create_table "koopamilya_abs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.integer "min_age"
    t.integer "max_age"
    t.integer "insured_type"
    t.integer "exit_age"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "groupings"
  end

  create_table "koopamilya_pbs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "koopamilya_ab_id"
    t.decimal "coverage_amount", precision: 15, scale: 2
    t.bigint "benefit_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_koopamilya_pbs_on_benefit_id"
    t.index ["koopamilya_ab_id"], name: "index_koopamilya_pbs_on_koopamilya_ab_id"
  end

  create_table "life_invoice_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "invoicable_type", null: false
    t.bigint "invoicable_id", null: false
    t.integer "status", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["invoicable_type", "invoicable_id"], name: "index_life_invoice_requests_on_invoicable"
  end

  create_table "linked_pfrs_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.bigint "pfrs_account_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_linked_pfrs_accounts_on_account_id"
    t.index ["pfrs_account_id"], name: "index_linked_pfrs_accounts_on_pfrs_account_id"
  end

  create_table "loan_insurance_batches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "coop_member_id", null: false
    t.bigint "group_remit_id", null: false
    t.integer "age"
    t.date "effectivity_date"
    t.date "expiry_date"
    t.date "date_release"
    t.date "date_mature"
    t.integer "terms"
    t.decimal "unused", precision: 15, scale: 4
    t.decimal "premium", precision: 15, scale: 4
    t.decimal "premium_due", precision: 15, scale: 4
    t.decimal "coop_sf_amount", precision: 15, scale: 4
    t.decimal "agent_sf_amount", precision: 15, scale: 4
    t.boolean "valid_health_dec", default: false
    t.decimal "loan_amount", precision: 10, scale: 2
    t.bigint "loan_insurance_rate_id"
    t.boolean "reinsurance"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "loan_insurance_loan_id"
    t.integer "insurance_status"
    t.integer "status"
    t.boolean "terminated"
    t.date "terminate_date"
    t.integer "unused_loan_id"
    t.decimal "excess", precision: 10, scale: 2, default: "0.0"
    t.boolean "substandard", default: false
    t.boolean "for_md", default: false
    t.string "first_name"
    t.string "middle_name"
    t.string "last_name"
    t.date "birthdate"
    t.string "civil_status"
    t.bigint "process_claim_id"
    t.string "reference_id"
    t.decimal "system_premium", precision: 15, scale: 4, default: "0.0"
    t.decimal "adjusted_prem", precision: 15, scale: 4, default: "0.0"
    t.decimal "adjusted_cov", precision: 10, scale: 2, default: "0.0"
    t.decimal "adjusted_unuse", precision: 15, scale: 4, default: "0.0"
    t.decimal "adjusted_coop_sf", precision: 15, scale: 4, default: "0.0"
    t.decimal "adjusted_agent_sf", precision: 15, scale: 4, default: "0.0"
    t.decimal "adjusted_premium_due", precision: 15, scale: 4, default: "0.0"
    t.decimal "system_unused", precision: 15, scale: 2, default: "0.0"
    t.string "old_cov_code"
    t.string "old_mem_code"
    t.integer "payment_category", default: 0
    t.boolean "grace_period", default: false
    t.decimal "grace_period_prem", precision: 16, scale: 2, default: "0.0"
    t.integer "re_entry"
    t.integer "re_entry_batch_id"
    t.bigint "invoice_id"
    t.string "creator_type"
    t.bigint "creator_id"
    t.string "editor_type"
    t.bigint "editor_id"
    t.string "reference_no"
    t.index ["coop_member_id"], name: "index_loan_insurance_batches_on_coop_member_id"
    t.index ["creator_type", "creator_id"], name: "index_loan_insurance_batches_on_creator"
    t.index ["editor_type", "editor_id"], name: "index_loan_insurance_batches_on_editor"
    t.index ["group_remit_id"], name: "index_loan_insurance_batches_on_group_remit_id"
    t.index ["invoice_id"], name: "index_loan_insurance_batches_on_invoice_id"
    t.index ["loan_insurance_loan_id"], name: "index_loan_insurance_batches_on_loan_insurance_loan_id"
    t.index ["loan_insurance_rate_id"], name: "index_loan_insurance_batches_on_loan_insurance_rate_id"
    t.index ["process_claim_id"], name: "index_loan_insurance_batches_on_process_claim_id"
  end

  create_table "loan_insurance_details", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_id", null: false
    t.decimal "unused", precision: 10, scale: 2
    t.decimal "loan_amount", precision: 10, scale: 2
    t.decimal "premium_due", precision: 10, scale: 2
    t.decimal "substandard_rate", precision: 10, scale: 2
    t.boolean "terminated"
    t.date "terminate_date"
    t.boolean "reinsurance"
    t.integer "terms"
    t.date "date_release"
    t.date "date_mature"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "loan_insurance_loan_id", null: false
    t.bigint "loan_insurance_rate_id", null: false
    t.bigint "loan_insurance_retention_id", null: false
    t.index ["batch_id"], name: "index_loan_insurance_details_on_batch_id"
    t.index ["loan_insurance_loan_id"], name: "index_loan_insurance_details_on_loan_insurance_loan_id"
    t.index ["loan_insurance_rate_id"], name: "index_loan_insurance_details_on_loan_insurance_rate_id"
    t.index ["loan_insurance_retention_id"], name: "index_loan_insurance_details_on_loan_insurance_retention_id"
  end

  create_table "loan_insurance_loans", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.bigint "cooperative_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "for_sii", default: false
    t.index ["cooperative_id"], name: "index_loan_insurance_loans_on_cooperative_id"
  end

  create_table "loan_insurance_rates", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "min_age"
    t.integer "max_age"
    t.decimal "monthly_rate", precision: 5, scale: 2
    t.decimal "annual_rate", precision: 5, scale: 2
    t.decimal "daily_rate", precision: 5, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "agreement_id", null: false
    t.decimal "min_amount", precision: 15, scale: 2
    t.decimal "max_amount", precision: 15, scale: 2
    t.decimal "coop_sf", precision: 10, scale: 2
    t.decimal "agent_sf", precision: 10, scale: 2
    t.decimal "nel", precision: 10, scale: 2
    t.decimal "nml", precision: 10, scale: 2
    t.integer "contestability"
    t.decimal "markup_rate", precision: 10, scale: 6
    t.decimal "markup_sf", precision: 10, scale: 4
    t.decimal "grace_period_rate", precision: 10, scale: 2, default: "0.0"
    t.bigint "creator_id"
    t.bigint "editor_id"
    t.boolean "active", default: true
    t.index ["agreement_id"], name: "index_loan_insurance_rates_on_agreement_id"
    t.index ["creator_id"], name: "index_loan_insurance_rates_on_creator_id"
    t.index ["editor_id"], name: "index_loan_insurance_rates_on_editor_id"
  end

  create_table "loan_insurance_rates_copy1", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "min_age"
    t.integer "max_age"
    t.decimal "monthly_rate", precision: 5, scale: 2
    t.decimal "annual_rate", precision: 5, scale: 2
    t.decimal "daily_rate", precision: 5, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "agreement_id", null: false
    t.decimal "min_amount", precision: 15, scale: 2
    t.decimal "max_amount", precision: 15, scale: 2
    t.index ["agreement_id"], name: "index_loan_insurance_rates_on_agreement_id"
  end

  create_table "loan_insurance_retentions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.decimal "amount", precision: 15, scale: 2
    t.boolean "active"
    t.date "date_activated"
    t.date "date_deactivated"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "loan_insurance_riders", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "rate_id", null: false
    t.bigint "benefit_id", null: false
    t.decimal "coverage_amount", precision: 10
    t.decimal "premium", precision: 10
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "principal_amount"
    t.decimal "annual_prem_rate", precision: 10, scale: 4
    t.decimal "monthly_prem_rate", precision: 10, scale: 4
    t.decimal "coop_sf", precision: 10, scale: 4
    t.decimal "agent_sf", precision: 10, scale: 4
    t.index ["benefit_id"], name: "index_loan_insurance_riders_on_benefit_id"
    t.index ["rate_id"], name: "index_loan_insurance_riders_on_rate_id"
  end

  create_table "lppi_proposals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id"
    t.boolean "with_overage"
    t.boolean "with_tpd"
    t.boolean "with_adb"
    t.boolean "with_add"
    t.decimal "life_rate", precision: 10
    t.decimal "total_rate", precision: 10
    t.string "creator_type"
    t.bigint "creator_id"
    t.string "editor_type"
    t.bigint "editor_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cooperative_id"], name: "index_lppi_proposals_on_cooperative_id"
    t.index ["creator_type", "creator_id"], name: "index_lppi_proposals_on_creator"
    t.index ["editor_type", "editor_id"], name: "index_lppi_proposals_on_editor"
  end

  create_table "lppi_rate_matrices", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "min_age"
    t.integer "max_age"
    t.decimal "min_coverage", precision: 20, scale: 2
    t.decimal "max_coverage", precision: 20, scale: 2
    t.decimal "min_annual_rate", precision: 10, scale: 4
    t.decimal "max_annual_rate", precision: 10, scale: 4
    t.decimal "max_allowed_comm", precision: 10, scale: 4
    t.decimal "annual_rate_tpd", precision: 10, scale: 4
    t.decimal "annual_rate_add", precision: 10, scale: 4
    t.decimal "annual_rate_adb", precision: 10, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "member_age_distributions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "gyrt_proposal_id"
    t.bigint "gyrt_rate_id"
    t.integer "member_count"
    t.integer "age"
    t.decimal "distri_rate", precision: 10, scale: 5
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gyrt_proposal_id"], name: "index_member_age_distributions_on_gyrt_proposal_id"
    t.index ["gyrt_rate_id"], name: "index_member_age_distributions_on_gyrt_rate_id"
  end

  create_table "member_dependents", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.string "suffix"
    t.date "birth_date"
    t.string "relationship"
    t.bigint "member_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["member_id"], name: "index_member_dependents_on_member_id"
  end

  create_table "members", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.string "suffix"
    t.string "email"
    t.string "mobile_number"
    t.date "birth_date"
    t.string "birth_place"
    t.string "gender"
    t.string "sss_no"
    t.string "tin_no"
    t.string "address"
    t.string "civil_status"
    t.string "legal_spouse"
    t.float "height"
    t.float "weight"
    t.string "occupation"
    t.string "employer"
    t.string "work_address"
    t.string "work_phone_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "street"
    t.bigint "geo_region_id"
    t.bigint "geo_province_id"
    t.bigint "geo_municipality_id"
    t.bigint "geo_barangay_id"
    t.decimal "total_loan_amount", precision: 15, scale: 2, default: "0.0"
    t.boolean "for_reinsurance", default: false
    t.index ["first_name", "last_name", "birth_date"], name: "idx_member_name_birth"
    t.index ["geo_barangay_id"], name: "index_members_on_geo_barangay_id"
    t.index ["geo_municipality_id"], name: "index_members_on_geo_municipality_id"
    t.index ["geo_province_id"], name: "index_members_on_geo_province_id"
    t.index ["geo_region_id"], name: "index_members_on_geo_region_id"
  end

  create_table "moas", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_id"
    t.string "moa_no"
    t.date "notarized_date"
    t.date "moa_signed_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "type_plan"
    t.index ["proposal_id"], name: "index_moas_on_proposal_id"
  end

  create_table "nonlife_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.integer "account_type"
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ref_code"
    t.string "ref_parent_code"
  end

  create_table "nonlife_invoice_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "policy_id"
    t.string "policyholder_name"
    t.text "policyholder_address"
    t.decimal "net_amount", precision: 15, scale: 2
    t.decimal "amount", precision: 15, scale: 2
    t.decimal "vat", precision: 15, scale: 2
    t.string "agent"
    t.string "plan"
    t.string "branch_code"
    t.string "requestor_name"
    t.string "policy_number"
    t.integer "status", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "dst", precision: 10, scale: 2
    t.decimal "lgt", precision: 10, scale: 2
    t.decimal "pt", precision: 10, scale: 2
    t.decimal "ra", precision: 10, scale: 2
    t.decimal "coc_vf", precision: 10, scale: 2
    t.decimal "coc_sys", precision: 10, scale: 2
    t.decimal "coc_oth", precision: 10, scale: 2
    t.decimal "coc_bc", precision: 10, scale: 2
    t.decimal "nf", precision: 10, scale: 2
    t.decimal "sf", precision: 10, scale: 2
    t.decimal "oth", precision: 10, scale: 2
    t.decimal "fst", precision: 10
    t.string "fao"
    t.string "coop_branch"
  end

  create_table "noticed_events", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "type"
    t.string "record_type"
    t.bigint "record_id"
    t.text "params", size: :long, collation: "utf8mb4_bin"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "notifications_count"
    t.index ["record_type", "record_id"], name: "index_noticed_events_on_record"
    t.check_constraint "json_valid(`params`)", name: "noticed_events_chk_1"
  end

  create_table "noticed_notifications", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "type"
    t.bigint "event_id", null: false
    t.string "recipient_type", null: false
    t.bigint "recipient_id", null: false
    t.datetime "read_at", precision: nil
    t.datetime "seen_at", precision: nil
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["event_id"], name: "index_noticed_notifications_on_event_id"
    t.index ["recipient_type", "recipient_id"], name: "index_noticed_notifications_on_recipient"
  end

  create_table "notifications", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.text "message"
    t.string "notifiable_type", null: false
    t.bigint "notifiable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "viewed", default: false
    t.bigint "process_coverage_id"
    t.index ["notifiable_type", "notifiable_id"], name: "index_notifications_on_notifiable"
    t.index ["process_coverage_id"], name: "index_notifications_on_process_coverage_id"
  end

  create_table "officers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "last_name"
    t.string "first_name"
    t.string "middle_name"
    t.string "suffx"
    t.string "birth_day"
    t.string "designation"
    t.boolean "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "suffix"
  end

  create_table "payees", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "address"
    t.text "description"
    t.string "contact_number"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "payee_type"
    t.string "code"
    t.bigint "cooperative_id"
    t.index ["cooperative_id"], name: "index_payees_on_cooperative_id"
  end

  create_table "payment_receipts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "payment_id"
    t.integer "status", default: 0
    t.date "receipt_date"
    t.decimal "amount", precision: 15, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "receipt_no"
    t.text "particulars"
    t.boolean "cash"
    t.boolean "check"
    t.string "accountable_type"
    t.bigint "accountable_id"
    t.date "deposit_date"
    t.bigint "creator_id"
    t.bigint "editor_id"
    t.date "cancelled_date"
    t.date "post_date"
    t.bigint "branch_id"
    t.integer "product_category", default: 0
    t.boolean "vatable", default: false
    t.string "payor"
    t.string "payor_address"
    t.string "payor_tin"
    t.string "fao"
    t.string "code"
    t.index ["accountable_type", "accountable_id"], name: "index_payment_receipts_on_accountable"
    t.index ["branch_id"], name: "index_payment_receipts_on_branch_id"
    t.index ["creator_id"], name: "index_payment_receipts_on_creator_id"
    t.index ["editor_id"], name: "index_payment_receipts_on_editor_id"
    t.index ["payment_id"], name: "index_payment_receipts_on_payment_id"
  end

  create_table "payments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "receipt"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "payable_type", null: false
    t.bigint "payable_id", null: false
    t.integer "status", default: 0
    t.decimal "amount", precision: 15, scale: 2
    t.bigint "cashier_entry_id"
    t.index ["cashier_entry_id"], name: "index_payments_on_cashier_entry_id"
    t.index ["payable_type", "payable_id"], name: "index_payments_on_payable"
  end

  create_table "pfrs_cohorts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.integer "year"
    t.integer "profitability_group"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "pfrs_contractual_service_margins", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "pfrs_insurance_contract_id", null: false
    t.decimal "initial_csm", precision: 10, scale: 2
    t.decimal "remaining_csm", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pfrs_insurance_contract_id"], name: "index_pfrs_csm_on_pfrs_ic"
  end

  create_table "pfrs_coverages", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "batchable_type", null: false
    t.bigint "batchable_id", null: false
    t.bigint "pfrs_ifrs_group_id", null: false
    t.date "start_date"
    t.date "end_date"
    t.decimal "premium", precision: 10, scale: 2
    t.decimal "monthly_rate", precision: 10, scale: 2
    t.integer "pfrs_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "service_fee", precision: 10, scale: 2
    t.decimal "sf_monthly", precision: 10, scale: 2
    t.index ["batchable_type", "batchable_id"], name: "index_pfrs_coverages_on_batchable"
    t.index ["pfrs_ifrs_group_id"], name: "index_pfrs_coverages_on_pfrs_ifrs_group_id"
  end

  create_table "pfrs_discount_rates", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "year"
    t.decimal "rate", precision: 5, scale: 3
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "pfrs_fulfillment_cash_flows", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "insurance_contract_id", null: false
    t.string "cash_flow_type"
    t.decimal "amount", precision: 15, scale: 2
    t.date "expected_date"
    t.decimal "present_value", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["insurance_contract_id"], name: "index_pfrs_fulfillment_cash_flows_on_insurance_contract_id"
  end

  create_table "pfrs_gen_ledgers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "ledgerable_type", null: false
    t.bigint "ledgerable_id", null: false
    t.date "transaction_date"
    t.bigint "pfrs_ifrs_account_id", null: false
    t.bigint "treasury_account_id", null: false
    t.integer "entry_type"
    t.decimal "amount", precision: 10, scale: 2
    t.integer "status", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ledgerable_type", "ledgerable_id"], name: "index_pfrs_gen_ledgers_on_ledgerable"
    t.index ["pfrs_ifrs_account_id"], name: "index_pfrs_gen_ledgers_on_pfrs_ifrs_account_id"
    t.index ["treasury_account_id"], name: "index_pfrs_gen_ledgers_on_treasury_account_id"
  end

  create_table "pfrs_general_ledgers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "account_id", null: false
    t.integer "ledger_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "ledger_id"
    t.index ["account_id"], name: "index_pfrs_general_ledgers_on_account_id"
    t.index ["ledger_id"], name: "index_pfrs_general_ledgers_on_ledger_id"
  end

  create_table "pfrs_ifrs_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "code"
    t.integer "account_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "pfrs_ifrs_groups", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "group_type"
    t.date "end_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "pfrs_insurance_contracts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "contractable_type", null: false
    t.bigint "contractable_id", null: false
    t.bigint "pfrs_cohort_id", null: false
    t.date "start_date"
    t.date "end_date"
    t.integer "term"
    t.decimal "total_premium", precision: 15, scale: 2
    t.decimal "discount_rate", precision: 5, scale: 3
    t.integer "measure_model"
    t.integer "status", default: 0
    t.decimal "coop_sf", precision: 10, scale: 2
    t.decimal "agent_sf", precision: 5, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contractable_type", "contractable_id"], name: "index_pfrs_insurance_contracts_on_contractable"
    t.index ["pfrs_cohort_id"], name: "index_pfrs_insurance_contracts_on_pfrs_cohort_id"
  end

  create_table "pfrs_revenue_recognitions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "pfrs_insurance_contract_id", null: false
    t.date "period_start"
    t.date "period_end"
    t.decimal "recognize_revenue", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["pfrs_insurance_contract_id"], name: "index_pfrs_revenue_recognitions_on_pfrs_insurance_contract_id"
  end

  create_table "plan_units", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "plan_id"
    t.string "name"
    t.decimal "total_prem", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["plan_id"], name: "index_plan_units_on_plan_id"
  end

  create_table "plans", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.text "description"
    t.integer "entry_age_from"
    t.integer "entry_age_to"
    t.integer "exit_age"
    t.integer "min_participation"
    t.string "acronym"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.boolean "dependable", default: false
    t.boolean "micro"
    t.integer "plan_type"
    t.integer "category", default: 0
  end

  create_table "process_claims", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id", null: false
    t.bigint "agreement_id", null: false
    t.date "date_incident"
    t.integer "entry_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "claimant_email"
    t.string "claimant_contact_no"
    t.bigint "agreement_benefit_id"
    t.string "claimant_name"
    t.string "relationship"
    t.integer "claim_route"
    t.integer "age"
    t.bigint "cause_id"
    t.date "date_file"
    t.boolean "claim_filed"
    t.boolean "processing"
    t.boolean "approval"
    t.boolean "payment"
    t.bigint "claim_type_id"
    t.integer "status"
    t.integer "payout_type"
    t.bigint "claim_type_nature_id"
    t.bigint "claim_retrieval_id"
    t.string "old_code"
    t.bigint "user_id"
    t.string "insurable_type", null: false
    t.bigint "insurable_id", null: false
    t.bigint "coop_branch_id"
    t.date "date_release"
    t.string "mode_payment"
    t.index ["agreement_benefit_id"], name: "index_process_claims_on_agreement_benefit_id"
    t.index ["agreement_id"], name: "index_process_claims_on_agreement_id"
    t.index ["cause_id"], name: "index_process_claims_on_cause_id"
    t.index ["claim_retrieval_id"], name: "index_process_claims_on_claim_retrieval_id"
    t.index ["claim_type_id"], name: "index_process_claims_on_claim_type_id"
    t.index ["claim_type_nature_id"], name: "index_process_claims_on_claim_type_nature_id"
    t.index ["coop_branch_id"], name: "index_process_claims_on_coop_branch_id"
    t.index ["cooperative_id"], name: "index_process_claims_on_cooperative_id"
    t.index ["insurable_type", "insurable_id"], name: "index_process_claims_on_insurable"
    t.index ["user_id"], name: "index_process_claims_on_user_id"
  end

  create_table "process_coverages", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "group_remit_id"
    t.bigint "agent_id"
    t.date "effectivity"
    t.date "expiry"
    t.integer "status"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "processor_id"
    t.bigint "approver_id"
    t.boolean "reprocess"
    t.date "process_date"
    t.date "evaluate_date"
    t.bigint "who_processed_id"
    t.bigint "who_approved_id"
    t.bigint "team_id"
    t.date "reprocess_date"
    t.integer "reprocess_status"
    t.boolean "for_invoice", default: false
    t.bigint "branch_id"
    t.index ["agent_id"], name: "index_process_coverages_on_agent_id"
    t.index ["approver_id"], name: "index_process_coverages_on_approver_id"
    t.index ["branch_id"], name: "index_process_coverages_on_branch_id"
    t.index ["group_remit_id"], name: "index_process_coverages_on_group_remit_id"
    t.index ["processor_id"], name: "index_process_coverages_on_processor_id"
    t.index ["team_id"], name: "index_process_coverages_on_team_id"
    t.index ["who_approved_id"], name: "index_process_coverages_on_who_approved_id"
    t.index ["who_processed_id"], name: "index_process_coverages_on_who_processed_id"
  end

  create_table "process_remarks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "process_coverage_id"
    t.text "remark"
    t.integer "status"
    t.string "user_type"
    t.bigint "user_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["process_coverage_id"], name: "index_process_remarks_on_process_coverage_id"
    t.index ["user_type", "user_id"], name: "index_process_remarks_on_user"
  end

  create_table "process_tracks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "status"
    t.integer "route_id"
    t.bigint "user_id", null: false
    t.string "trackable_type", null: false
    t.bigint "trackable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trackable_type", "trackable_id"], name: "index_process_tracks_on_trackable"
    t.index ["user_id"], name: "index_process_tracks_on_user_id"
  end

  create_table "product_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.decimal "coverage_amount", precision: 10, scale: 2
    t.decimal "premium", precision: 10, scale: 2
    t.bigint "agreement_benefit_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "benefit_id", null: false
    t.integer "duration"
    t.integer "residency_floor"
    t.integer "residency_ceiling"
    t.string "benefit_type"
    t.boolean "main"
    t.integer "max_confinement", default: 10
    t.integer "begin_confinement", default: 0
    t.index ["agreement_benefit_id"], name: "index_product_benefits_on_agreement_benefit_id"
    t.index ["benefit_id"], name: "index_product_benefits_on_benefit_id"
  end

  create_table "product_categories", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "product_line_id"
    t.string "name"
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["product_line_id"], name: "index_product_categories_on_product_line_id"
  end

  create_table "product_lines", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "progress_trackers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.float "progress"
    t.string "trackable_type", null: false
    t.bigint "trackable_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["trackable_type", "trackable_id"], name: "index_progress_trackers_on_trackable"
  end

  create_table "proposal_annivs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_id"
    t.bigint "anniv_type_id"
    t.string "mon"
    t.integer "day"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["anniv_type_id"], name: "index_proposal_annivs_on_anniv_type_id"
    t.index ["proposal_id"], name: "index_proposal_annivs_on_proposal_id"
  end

  create_table "proposal_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "proposal_type"
    t.bigint "proposal_id"
    t.bigint "benefit_id"
    t.decimal "cov_amount", precision: 15, scale: 3
    t.decimal "prem", precision: 15, scale: 3
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_proposal_benefits_on_benefit_id"
    t.index ["proposal_type", "proposal_id"], name: "index_proposal_benefits_on_proposal"
  end

  create_table "proposal_contestables", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_id"
    t.bigint "contestability_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["contestability_id"], name: "index_proposal_contestables_on_contestability_id"
    t.index ["proposal_id"], name: "index_proposal_contestables_on_proposal_id"
  end

  create_table "proposal_insured_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_insured_id"
    t.bigint "benefit_id"
    t.decimal "cov_amount", precision: 15, scale: 2
    t.decimal "premium", precision: 15, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_proposal_insured_benefits_on_benefit_id"
    t.index ["proposal_insured_id"], name: "index_proposal_insured_benefits_on_proposal_insured_id"
  end

  create_table "proposal_insured_loadings", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_insured_id"
    t.bigint "gyrt_loading_id"
    t.string "name"
    t.decimal "rate", precision: 15, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gyrt_loading_id"], name: "index_proposal_insured_loadings_on_gyrt_loading_id"
    t.index ["proposal_insured_id"], name: "index_proposal_insured_loadings_on_proposal_insured_id"
  end

  create_table "proposal_insureds", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_id"
    t.bigint "insured_type_id"
    t.decimal "total_prem", precision: 15, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name"
    t.index ["insured_type_id"], name: "index_proposal_insureds_on_insured_type_id"
    t.index ["proposal_id"], name: "index_proposal_insureds_on_proposal_id"
  end

  create_table "proposal_officers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_id"
    t.bigint "officer_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["officer_id"], name: "index_proposal_officers_on_officer_id"
    t.index ["proposal_id"], name: "index_proposal_officers_on_proposal_id"
  end

  create_table "proposals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id", null: false
    t.integer "ave_age"
    t.decimal "total_premium", precision: 10, scale: 2
    t.decimal "coop_sf", precision: 10, scale: 2
    t.decimal "agent_sf", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "minimum_participation"
    t.string "proposal_no"
    t.index ["cooperative_id"], name: "index_proposals_on_cooperative_id"
  end

  create_table "rate_tables", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "proposal_id"
    t.bigint "gyrt_rate_id"
    t.integer "count"
    t.decimal "qx", precision: 10, scale: 4
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["gyrt_rate_id"], name: "index_rate_tables_on_gyrt_rate_id"
    t.index ["proposal_id"], name: "index_rate_tables_on_proposal_id"
  end

  create_table "read_messages", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "claim_remark_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claim_remark_id"], name: "index_read_messages_on_claim_remark_id"
    t.index ["user_id", "claim_remark_id"], name: "index_read_messages_on_user_id_and_claim_remark_id", unique: true
    t.index ["user_id"], name: "index_read_messages_on_user_id"
  end

  create_table "reference_receipt_group_remits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "reference_receipt_id", null: false
    t.bigint "group_remit_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "agreement_id"
    t.decimal "amount", precision: 15, scale: 2
    t.string "plan"
    t.string "referencable_type"
    t.bigint "referencable_id"
    t.index ["agreement_id"], name: "index_reference_receipt_group_remits_on_agreement_id"
    t.index ["group_remit_id"], name: "index_reference_receipt_group_remits_on_group_remit_id"
    t.index ["referencable_type", "referencable_id"], name: "index_reference_receipt_group_remits_on_referencable"
    t.index ["reference_receipt_id"], name: "index_reference_receipt_group_remits_on_reference_receipt_id"
  end

  create_table "reference_receipts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "ref_no"
    t.date "ref_date"
    t.bigint "created_by_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "ar_type"
    t.index ["created_by_id"], name: "index_reference_receipts_on_created_by_id"
  end

  create_table "reinsurance_batches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "batch_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.date "ri_date"
    t.date "ri_effectivity"
    t.date "ri_expiry"
    t.integer "ri_terms"
    t.bigint "reinsurance_member_id"
    t.index ["batch_id"], name: "index_reinsurance_batches_on_batch_id"
    t.index ["reinsurance_member_id"], name: "index_reinsurance_batches_on_reinsurance_member_id"
  end

  create_table "reinsurance_members", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "reinsurance_id"
    t.bigint "member_id"
    t.decimal "total_loan_amount", precision: 20, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "ri_amount", precision: 10, scale: 2
    t.decimal "ri_prem", precision: 10, scale: 2
    t.index ["member_id"], name: "index_reinsurance_members_on_member_id"
    t.index ["reinsurance_id"], name: "index_reinsurance_members_on_reinsurance_id"
  end

  create_table "reinsurances", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.date "date_from"
    t.date "date_to"
    t.decimal "ri_total_amount", precision: 10
    t.decimal "ri_total_prem", precision: 10
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "reinsurer_ri_batches", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "reinsurance_batch_id"
    t.bigint "reinsurer_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["reinsurance_batch_id"], name: "index_reinsurer_ri_batches_on_reinsurance_batch_id"
    t.index ["reinsurer_id"], name: "index_reinsurer_ri_batches_on_reinsurer_id"
  end

  create_table "reinsurers", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "short_name"
    t.string "address"
    t.string "contact_no"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "relationships", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "remarks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.text "remark"
    t.string "remarkable_type", null: false
    t.bigint "remarkable_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["remarkable_type", "remarkable_id"], name: "index_remarks_on_remarkable"
    t.index ["user_id"], name: "index_remarks_on_user_id"
  end

  create_table "reports", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name"
    t.integer "status"
    t.integer "report_type"
    t.string "job_id"
    t.string "file_path"
    t.timestamp "job_done_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_reports_on_user_id"
  end

  create_table "sip_abs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.integer "min_age"
    t.integer "max_age"
    t.integer "insured_type"
    t.integer "exit_age"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "sip_pbs", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "sip_ab_id"
    t.bigint "benefit_id"
    t.decimal "coverage_amount", precision: 15, scale: 2
    t.decimal "premium", precision: 15, scale: 2
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "plan_unit_id"
    t.index ["benefit_id"], name: "index_sip_pbs_on_benefit_id"
    t.index ["plan_unit_id"], name: "index_sip_pbs_on_plan_unit_id"
    t.index ["sip_ab_id"], name: "index_sip_pbs_on_sip_ab_id"
  end

  create_table "special_arrangements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "agreement_id"
    t.text "arrangement"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agreement_id"], name: "index_special_arrangements_on_agreement_id"
  end

  create_table "targets", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "agent_id", null: false
    t.bigint "plan_id", null: false
    t.bigint "geo_region_id", null: false
    t.bigint "territory_id", null: false
    t.decimal "amount", precision: 15, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "fiscal_year_id"
    t.index ["agent_id"], name: "index_targets_on_agent_id"
    t.index ["fiscal_year_id"], name: "index_targets_on_fiscal_year_id"
    t.index ["geo_region_id"], name: "index_targets_on_geo_region_id"
    t.index ["plan_id"], name: "index_targets_on_plan_id"
    t.index ["territory_id"], name: "index_targets_on_territory_id"
  end

  create_table "team_districts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "team_id", null: false
    t.bigint "cooperative_id", null: false
    t.bigint "coop_branch_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["coop_branch_id"], name: "index_team_districts_on_coop_branch_id"
    t.index ["cooperative_id"], name: "index_team_districts_on_cooperative_id"
    t.index ["team_id"], name: "index_team_districts_on_team_id"
  end

  create_table "teams", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "branch_id"
    t.index ["branch_id"], name: "index_teams_on_branch_id"
  end

  create_table "territories", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "coso_id"
    t.index ["coso_id"], name: "index_territories_on_coso_id"
  end

  create_table "transferred_businesses", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "coop_member_id", null: false
    t.bigint "agreement_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agreement_id"], name: "index_transferred_businesses_on_agreement_id"
    t.index ["coop_member_id"], name: "index_transferred_businesses_on_coop_member_id"
  end

  create_table "transmittal_ors", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "transmittal_id"
    t.string "transmittable_type"
    t.bigint "transmittable_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "receipt_number"
    t.index ["transmittable_type", "transmittable_id"], name: "index_transmittal_ors_on_transmittable"
    t.index ["transmittal_id"], name: "index_transmittal_ors_on_transmittal_id"
  end

  create_table "transmittals", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "code"
    t.string "description"
    t.integer "transmittal_type"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.index ["user_id"], name: "index_transmittals_on_user_id"
  end

  create_table "treasury_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.integer "account_type"
    t.boolean "is_check_account", default: false
    t.string "contact_number"
    t.string "address"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
    t.integer "account_category"
    t.string "account_number"
    t.string "old_code"
    t.string "parent_code"
    t.integer "children", default: 0
    t.bigint "pfrs_ifrs_account_id"
    t.string "ref_parent_code"
    t.string "ref_code"
    t.index ["pfrs_ifrs_account_id"], name: "index_treasury_accounts_on_pfrs_ifrs_account_id"
  end

  create_table "treasury_billing_statements", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "bs_no"
    t.date "bs_date"
    t.bigint "cashier_entry_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cashier_entry_id"], name: "index_treasury_billing_statements_on_cashier_entry_id"
  end

  create_table "treasury_business_checks", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "check_number"
    t.date "check_date"
    t.decimal "amount", precision: 15, scale: 2
    t.integer "check_type"
    t.bigint "voucher_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0
    t.text "notes"
    t.string "payee"
    t.bigint "employee_id", null: false
    t.index ["employee_id"], name: "index_treasury_business_checks_on_employee_id"
    t.index ["voucher_id"], name: "index_treasury_business_checks_on_voucher_id"
  end

  create_table "treasury_cashier_entries", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "or_no"
    t.date "or_date"
    t.string "entriable_type"
    t.bigint "entriable_id"
    t.decimal "amount", precision: 15, scale: 2, default: "0.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "status", default: 0
    t.decimal "vat", precision: 15, scale: 2, default: "0.0"
    t.decimal "discount", precision: 15, scale: 2, default: "0.0"
    t.decimal "net_amount", precision: 15, scale: 2, default: "0.0"
    t.decimal "withholding_tax", precision: 15, scale: 2, default: "0.0"
    t.boolean "vatable", default: false
    t.bigint "plan_id"
    t.bigint "employee_id"
    t.string "code"
    t.decimal "service_fee", precision: 15, scale: 2, default: "0.0"
    t.decimal "deposit", precision: 15, scale: 2, default: "0.0"
    t.bigint "agent_id"
    t.bigint "branch_id"
    t.decimal "unuse", precision: 15, scale: 2, default: "0.0"
    t.decimal "vat_exempt", precision: 15, scale: 2, default: "0.0"
    t.decimal "zero_rated", precision: 15, scale: 2, default: "0.0"
    t.decimal "vatable_amount", precision: 15, scale: 2, default: "0.0"
    t.boolean "insurance", default: false
    t.boolean "discounted", default: false
    t.text "particulars"
    t.decimal "agent_com", precision: 10, scale: 2, default: "0.0"
    t.bigint "group_remit_id"
    t.bigint "agreement_id"
    t.bigint "coop_branch_id"
    t.boolean "overage_premium?", default: false
    t.decimal "commission_rate", precision: 5, scale: 2, default: "0.0"
    t.date "post_date"
    t.date "cancelled_date"
    t.integer "product_category", default: 2
    t.bigint "editor_id"
    t.string "address"
    t.string "policy_number"
    t.string "fao"
    t.string "coop_branch_name"
    t.index ["agent_id"], name: "index_treasury_cashier_entries_on_agent_id"
    t.index ["agreement_id"], name: "index_treasury_cashier_entries_on_agreement_id"
    t.index ["branch_id"], name: "index_treasury_cashier_entries_on_branch_id"
    t.index ["coop_branch_id"], name: "index_treasury_cashier_entries_on_coop_branch_id"
    t.index ["editor_id"], name: "index_treasury_cashier_entries_on_editor_id"
    t.index ["employee_id"], name: "index_treasury_cashier_entries_on_employee_id"
    t.index ["entriable_type", "entriable_id"], name: "index_treasury_cashier_entries_on_entriable"
    t.index ["group_remit_id"], name: "index_treasury_cashier_entries_on_group_remit_id"
    t.index ["plan_id"], name: "index_treasury_cashier_entries_on_plan_id"
  end

  create_table "treasury_payment_types", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
  end

  create_table "treasury_payments", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.integer "payment_type"
    t.integer "check_no"
    t.decimal "amount", precision: 15, scale: 2
    t.bigint "account_id", null: false
    t.bigint "cashier_entry_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_treasury_payments_on_account_id"
    t.index ["cashier_entry_id"], name: "index_treasury_payments_on_cashier_entry_id"
  end

  create_table "treasury_pfrs_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.integer "account_type"
    t.string "code"
    t.string "parent_code"
    t.integer "children"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "treasury_sub_accounts", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "code"
  end

  create_table "underwriting_routes", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "name"
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "unit_avails", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "cooperative_id"
    t.bigint "plan_id"
    t.bigint "plan_unit_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cooperative_id"], name: "index_unit_avails_on_cooperative_id"
    t.index ["plan_id"], name: "index_unit_avails_on_plan_id"
    t.index ["plan_unit_id"], name: "index_unit_avails_on_plan_unit_id"
  end

  create_table "unit_benefits", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "plan_unit_id"
    t.bigint "benefit_id"
    t.decimal "coverage_amount", precision: 10, scale: 2
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["benefit_id"], name: "index_unit_benefits_on_benefit_id"
    t.index ["plan_unit_id"], name: "index_unit_benefits_on_plan_unit_id"
  end

  create_table "user_levels", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.bigint "user_id"
    t.bigint "authority_level_id"
    t.boolean "active"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["authority_level_id"], name: "index_user_levels_on_authority_level_id"
    t.index ["user_id"], name: "index_user_levels_on_user_id"
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "userable_id"
    t.string "userable_type"
    t.boolean "admin", default: false
    t.boolean "approved", default: false
    t.integer "rank"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "versions", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "item_type", limit: 191, null: false
    t.bigint "item_id", null: false
    t.string "event", null: false
    t.string "whodunnit"
    t.text "object", size: :long
    t.datetime "created_at"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
  end

  create_table "voucher_requests", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", options: "ENGINE=InnoDB ROW_FORMAT=DYNAMIC", force: :cascade do |t|
    t.string "requestable_type", null: false
    t.bigint "requestable_id", null: false
    t.decimal "amount", precision: 15, scale: 2
    t.integer "status"
    t.string "requester"
    t.text "particulars"
    t.integer "payment_type"
    t.integer "request_type"
    t.bigint "account_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_voucher_requests_on_account_id"
    t.index ["requestable_type", "requestable_id"], name: "index_voucher_requests_on_requestable"
  end

  add_foreign_key "accounting_journal_entries", "accounting_vouchers", column: "journal_id"
  add_foreign_key "accounting_vouchers", "branches"
  add_foreign_key "accounting_vouchers", "employees"
  add_foreign_key "accounting_vouchers", "treasury_accounts"
  add_foreign_key "accounting_vouchers", "voucher_requests", column: "request_id"
  add_foreign_key "accounts_beginning_balances", "treasury_accounts", column: "account_id"
  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "agents", "employees", column: "csa_id"
  add_foreign_key "agreements", "teams"
  add_foreign_key "agreements", "users", column: "creator_id"
  add_foreign_key "agreements", "users", column: "editor_id"
  add_foreign_key "agreements_coop_members", "agreements"
  add_foreign_key "agreements_coop_members", "coop_members"
  add_foreign_key "anniversaries", "agreements"
  add_foreign_key "batch_beneficiaries", "batches"
  add_foreign_key "batch_beneficiaries", "member_dependents"
  add_foreign_key "batch_dependents", "agreement_benefits"
  add_foreign_key "batch_dependents", "batches"
  add_foreign_key "batch_dependents", "member_dependents"
  add_foreign_key "batch_dependents", "treasury_cashier_entries", column: "invoice_id"
  add_foreign_key "batch_group_remits", "batches"
  add_foreign_key "batch_group_remits", "group_remits"
  add_foreign_key "batches", "agreement_benefits"
  add_foreign_key "batches", "coop_members"
  add_foreign_key "batches", "treasury_cashier_entries", column: "invoice_id"
  add_foreign_key "cf_availments", "cf_accounts"
  add_foreign_key "cf_availments", "process_claims"
  add_foreign_key "cf_availments", "users"
  add_foreign_key "claim_attachments", "claim_type_documents"
  add_foreign_key "claim_attachments", "process_claims"
  add_foreign_key "claim_causes", "process_claims"
  add_foreign_key "claim_payments", "process_claims"
  add_foreign_key "claim_remarks", "process_claims"
  add_foreign_key "claim_remarks", "users"
  add_foreign_key "claim_request_for_payments", "process_claims"
  add_foreign_key "coop_banks", "cooperatives"
  add_foreign_key "coop_branches", "cooperatives"
  add_foreign_key "coop_input_statuses", "coop_branches"
  add_foreign_key "coop_input_statuses", "group_remits"
  add_foreign_key "coop_member_dependents", "coop_members"
  add_foreign_key "coop_members", "coop_branches"
  add_foreign_key "coop_members", "cooperatives"
  add_foreign_key "coop_members", "members"
  add_foreign_key "coop_users", "coop_branches"
  add_foreign_key "coop_users", "cooperatives"
  add_foreign_key "cooperatives", "users", column: "creator_id"
  add_foreign_key "denied_agreements", "cooperatives"
  add_foreign_key "denied_agreements", "plans"
  add_foreign_key "denied_dependents", "batches"
  add_foreign_key "denied_dependents", "group_remits"
  add_foreign_key "denied_enrollees", "cooperatives"
  add_foreign_key "denied_members", "agreements"
  add_foreign_key "denied_members", "group_remits"
  add_foreign_key "dependent_health_decs", "batch_dependents"
  add_foreign_key "dependent_remarks", "batch_dependents"
  add_foreign_key "deposits", "reference_receipts"
  add_foreign_key "emp_approvers", "employees", column: "approver_id"
  add_foreign_key "employees", "branches"
  add_foreign_key "employees", "departments"
  add_foreign_key "general_ledgers", "treasury_sub_accounts", column: "sub_account_id"
  add_foreign_key "group_remits", "agreements"
  add_foreign_key "group_remits", "coop_branches"
  add_foreign_key "group_remits", "users", column: "creator_id"
  add_foreign_key "health_dec_subquestions", "health_decs"
  add_foreign_key "invoice_receipts", "payment_receipts"
  add_foreign_key "invoice_receipts", "treasury_cashier_entries", column: "invoice_id"
  add_foreign_key "invoice_request_trackers", "treasury_cashier_entries", column: "invoice_id"
  add_foreign_key "linked_pfrs_accounts", "treasury_accounts", column: "account_id"
  add_foreign_key "linked_pfrs_accounts", "treasury_pfrs_accounts", column: "pfrs_account_id"
  add_foreign_key "loan_insurance_batches", "coop_members"
  add_foreign_key "loan_insurance_batches", "group_remits"
  add_foreign_key "loan_insurance_batches", "loan_insurance_loans"
  add_foreign_key "loan_insurance_batches", "loan_insurance_rates"
  add_foreign_key "loan_insurance_batches", "process_claims"
  add_foreign_key "loan_insurance_batches", "treasury_cashier_entries", column: "invoice_id"
  add_foreign_key "loan_insurance_details", "batches"
  add_foreign_key "loan_insurance_details", "loan_insurance_loans"
  add_foreign_key "loan_insurance_details", "loan_insurance_rates"
  add_foreign_key "loan_insurance_details", "loan_insurance_retentions"
  add_foreign_key "loan_insurance_loans", "cooperatives"
  add_foreign_key "loan_insurance_rates", "agreements"
  add_foreign_key "loan_insurance_rates", "users", column: "creator_id"
  add_foreign_key "loan_insurance_rates", "users", column: "editor_id"
  add_foreign_key "loan_insurance_rates_copy1", "agreements", name: "loan_insurance_rates_copy1_ibfk_1"
  add_foreign_key "loan_insurance_riders", "benefits"
  add_foreign_key "loan_insurance_riders", "loan_insurance_rates", column: "rate_id"
  add_foreign_key "member_dependents", "members"
  add_foreign_key "payees", "cooperatives"
  add_foreign_key "payment_receipts", "branches"
  add_foreign_key "payment_receipts", "users", column: "creator_id"
  add_foreign_key "payment_receipts", "users", column: "editor_id"
  add_foreign_key "payments", "treasury_cashier_entries", column: "cashier_entry_id"
  add_foreign_key "pfrs_contractual_service_margins", "pfrs_insurance_contracts"
  add_foreign_key "pfrs_coverages", "pfrs_ifrs_groups"
  add_foreign_key "pfrs_fulfillment_cash_flows", "pfrs_insurance_contracts", column: "insurance_contract_id"
  add_foreign_key "pfrs_gen_ledgers", "pfrs_ifrs_accounts"
  add_foreign_key "pfrs_gen_ledgers", "treasury_accounts"
  add_foreign_key "pfrs_general_ledgers", "general_ledgers", column: "ledger_id"
  add_foreign_key "pfrs_general_ledgers", "treasury_pfrs_accounts", column: "account_id"
  add_foreign_key "pfrs_insurance_contracts", "pfrs_cohorts"
  add_foreign_key "pfrs_revenue_recognitions", "pfrs_insurance_contracts"
  add_foreign_key "process_claims", "agreement_benefits", on_update: :nullify
  add_foreign_key "process_claims", "agreements"
  add_foreign_key "process_claims", "cooperatives"
  add_foreign_key "process_coverages", "employees", column: "approver_id"
  add_foreign_key "process_coverages", "employees", column: "processor_id"
  add_foreign_key "process_coverages", "employees", column: "who_approved_id"
  add_foreign_key "process_coverages", "employees", column: "who_processed_id"
  add_foreign_key "process_tracks", "users"
  add_foreign_key "product_benefits", "agreement_benefits"
  add_foreign_key "product_benefits", "benefits"
  add_foreign_key "proposals", "cooperatives"
  add_foreign_key "read_messages", "claim_remarks"
  add_foreign_key "read_messages", "users"
  add_foreign_key "reference_receipt_group_remits", "agreements"
  add_foreign_key "reference_receipt_group_remits", "group_remits"
  add_foreign_key "reference_receipt_group_remits", "reference_receipts"
  add_foreign_key "reference_receipts", "users", column: "created_by_id"
  add_foreign_key "reports", "users"
  add_foreign_key "sip_pbs", "plan_units"
  add_foreign_key "targets", "agents"
  add_foreign_key "targets", "geo_regions"
  add_foreign_key "targets", "plans"
  add_foreign_key "targets", "territories"
  add_foreign_key "team_districts", "coop_branches"
  add_foreign_key "team_districts", "cooperatives"
  add_foreign_key "team_districts", "teams"
  add_foreign_key "teams", "branches"
  add_foreign_key "territories", "employees", column: "coso_id"
  add_foreign_key "transferred_businesses", "agreements"
  add_foreign_key "transferred_businesses", "coop_members"
  add_foreign_key "transmittals", "users"
  add_foreign_key "treasury_billing_statements", "treasury_cashier_entries", column: "cashier_entry_id"
  add_foreign_key "treasury_business_checks", "accounting_vouchers", column: "voucher_id"
  add_foreign_key "treasury_business_checks", "employees"
  add_foreign_key "treasury_cashier_entries", "agents"
  add_foreign_key "treasury_cashier_entries", "branches"
  add_foreign_key "treasury_cashier_entries", "coop_branches"
  add_foreign_key "treasury_cashier_entries", "employees"
  add_foreign_key "treasury_cashier_entries", "users", column: "editor_id"
  add_foreign_key "treasury_payments", "treasury_accounts", column: "account_id"
  add_foreign_key "treasury_payments", "treasury_cashier_entries", column: "cashier_entry_id"
  add_foreign_key "voucher_requests", "treasury_accounts", column: "account_id"
end
