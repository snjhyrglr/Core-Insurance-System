require 'sidekiq/web'

Rails.application.routes.draw do
  namespace :accounting do
    resources :disbursements, only: [:index] do
      collection do
        get :test_data
      end
    end
  end
  namespace :agent do
  end
  resources :reference_receipts
  namespace :agents do
    get 'for_underwriting/index'
    get 'old_process_receipts/index'
    get 'collection_receipts/index'
    get 'collection_receipts/for_receipts'
    get 'remits_for_ors/index'
    get 'lppi_group_remits/index'
    get 'group_remits/index'
    get 'overall_remit', to: 'overall_remit#index', as: :overall_remit
    get 'pending_remits', to: 'overall_remit#pending_remits', as: :pending_remits
  end

  resources :lppi_proposals
  resources :gyrt_rates
  resources :gyrt_proposals
  resources :lppi_rate_matrices do
    get :selected_comm, on: :collection
  end

  resources :targets do
    get :reindex, on: :collection
  end

  resources :coverage_notifications
  # * API routes *#
  post 'api/nonlife/invoice_requests', action: :create, controller: 'api/nonlife/invoice_requests'
  get 'api/nonlife/invoice_requests', action: :index, controller: 'api/nonlife/invoice_requests'
  get 'api/nonlife/invoices', action: :index, controller: 'api/nonlife/invoices'
  get 'api/nonlife/collection_receipts', action: :index, controller: 'api/nonlife/payment_receipts'

  # * Non-Life routes *#
  namespace :nonlife do
    namespace :treasury do
      resources :accounts
    end
    resources :invoice_requests
  end

  # * Life Routes *#

  resources :fiscal_years
  resources :territories
  namespace :pfrs do
    resources :insurance_contracts do
      get 'index_cohorts', on: :collection
      get 'select_cohort', on: :member
    end
    resources :discount_rates
    resources :ifrs_groups
    resources :ifrs_accounts
  end

  resources :payment_receipts do
    get :reindex, on: :collection
    post :upload_payment, on: :member
    post :post_payment, on: :member
    post :add_invoices, on: :member
    delete :remove_invoice, on: :member
    get :new_invoices, on: :member
    get :render_payment_uploader, on: :member
    patch :cancel, on: :member
    resources :remarks, controller: 'payment_receipt_remarks'
  end

  resources :pfrs_general_ledgers
  namespace :treasury do
    resources :pfrs_accounts
  end
  get 'pdf_generator/generate_pdf'
  resources :relationships
  resources :agreement_requests
  resources :team_districts
  resources :banks
  resources :branches
  resources :employee_teams
  resources :teams do
    get :selected, on: :member
  end

  resources :demo_schedules

  resources :transmittals do
    get :remove_or, on: :member
    get :report, on: :collection
    get :reindex, on: :collection
  end

  resources :special_arrangements
  resources :sip_pbs
  resources :sip_abs
  resources :koopamilya_pbs
  resources :koopamilya_abs
  resources :reinsurance_members
  resources :reinsurer_ri_batches
  resources :reinsurers
  resources :claim_request_for_payments
  resources :claim_payments
  get 'actuarial/index'

  namespace :actuarial do
    resources :reserves
    resources :reserve_batches
  end

  resources :group_proposals
  resources :unit_benefits
  resources :plan_units do
    get :find_units, on: :member
  end
  resources :reinsurances do
    get :reserves_index, on: :collection
  end
  namespace :claims do
    resources :claim_types, :claim_documents, :claim_type_benefits, :claim_confinements, :claim_benefits, :claim_coverages, :claim_distributions, :claim_type_natures, :claim_type_agreements,
:claim_retrievals

    resources :cf_accounts do
      get :index_critical, to: 'cf_accounts#index_critical', on: :collection
    end

    resources :cf_replenishes do
      get :update_status, to: 'cf_replenishes#update_status', on: :member
    end
    resources :cf_availments do
      get :update_status, to: 'cf_availments#update_status', on: :member
    end
    resources :claim_coverage_reinsurances do
      get :claim_reinsurance_create, to: 'claim_coverage_reinsurances#claim_reinsurance_create', as: 'claim_ri_create', on: :collection
      get :claim_reinsurance_update, to: 'claim_coverage_reinsurances#claim_reinsurance_update', as: 'claim_ri_update', on: :member
      get :coverage_reinsurance_unreported, as: 'unreported', on: :member

    end

    resources :causes do
      post 'create_cause', to: 'causes#create'
    end
    resources :claim_attachments do
      get :attach_new_doc, on: :collection
    end

    resources :claim_type_documents do
      get :document_request, to: 'claim_type_documents#document_request', on: :member
    end

    resources :process_claims do
      get :cps_download, on: :collection
      get :new_coop, to: 'process_claims#new_coop', on: :collection
      post :create_coop, to: 'process_claims#create_coop', on: :collection
      get :index_coop, to: 'process_claims#index_coop', on: :collection
      get :index_show, on: :collection
      get :index_claim_type, on: :collection
      get :show_coop, on: :member
      get :claim_route, on: :member
      get :claims_file, on: :member
      get :claim_process, on: :member
      get :update_status, on: :member
      get :new_ca, to: 'process_claims#new_ca', on: :collection
      get :edit_ca, to: 'process_claims#edit_ca', on: :member
      get :edit_coop, to: 'process_claims#edit_coop', on: :member
      post :create_ca, to: 'process_claims#create_ca', on: :collection
      patch :update_ca, to: 'process_claims#update_ca', on: :member
      patch :update_coop, to: 'process_claims#update_coop', on: :member
      get :print_sheet, to: 'process_claims#print_sheet', on: :member
      # get :claims_dashboard, to: 'process_claims#claims_dashboard', on: :collection
      get :get_process, on: :member
      get :add_approver, on: :member
      get :destroy_approver, on: :collection
      # get :claimable, on: :collection
      resources :remarks
      # payment_procedures
      get :approve_claim_debit, on: :member
      post :request_payment, on: :member
    end

    resources :claim_remarks do
      get :new_status, to: 'claim_remarks#new_status', on: :collection
      post :create_status, to: 'claim_remarks#create_status', on: :collection
      get :message_history, to: 'claim_remarks#message_history', on: :collection
      get :read_message, on: :member
      get :unread_messages, on: :collection
    end
  end




  resources :documents
  resources :emp_approvers
  get 'med_directors/home'
  get 'med_director/index'

  resources :emp_agreements do
    get :transfer_index, on: :collection
    get :update_ea_selected, on: :collection
    patch :transfer_agreements, on: :collection
    get :inactive_sub, on: :member
  end
  # resources :denied_dependents

  resources :anniversaries, :agent_groups, :departments, :coop_users, :product_benefits

  resources :employees do
    get :transfer_branch, on: :member
    get :ua_listings, on: :collection
  end

  resources :plans do
    get :selected, on: :member
    get :show_rates, on: :member
    get :show_fields, on: :member
  end

  resources :dashboards, only: [] do
    collection do
      get :accounting
      get :actuarial
      get :admin
      get :admin_marketing
      get :agent
      get :branch_head
      get :claims
      get :coop
      get :coso
      get :csa
      get :mis
      get :or_report
      get :prod_report
      get :assign_branch
      get :prod_summary
      get :treasury
      get :sales_marketing
      get :und_inventory
    end
  end

  resources :analytics do
    get :claims, on: :collection
  end

  resources :user do
    get :approved, on: :member
    get :admin_dashboard, on: :collection
    get :set_role, on: :member
    get :emp_users, on: :collection
    get :show, on: :member
  end

  resources :agreement_benefits do
    get :selected, on: :member
  end

  resources :agreements do
    get :show_details, on: :member
    post :update_ors, on: :member
    get :selected, on: :member
    get :modal_list, on: :collection
    post :import_agreements, on: :collection
    post :import_rates, on: :member
    post :upload_masterlist, on: :member
    get :add_units, on: :member
    post :create_ab, on: :member
    get :masterlist, on: :member
    get :denied_members, on: :member
    delete :destroy_denied_members, on: :member
  end

  # resources :agreement_benefits
  # resources :plans
  # resources :agreements
  # resources :cooperatives
  resources :coop_types
  resources :geo_barangays

  resources :geo_municipalities do
    get :selected, on: :member
  end

  resources :geo_provinces do
    get :selected, on: :member
  end

  resources :geo_regions do
    get :selected, on: :member
  end
  # resources :agent_groups
  # resources :departments
  # /agents/1/cooperatives

  resources :agents, only: [:show]

  resources :agents do
    member do
      get :agent_reg_details  # This adds /agents/:id/lookup
      get :sales_invoices
      get :collection_receipts
    end

    resources :cooperatives, only: [:index, :show], controller: 'agents/cooperatives' do
      resources :agreements, only: [:show], controller: 'agents/cooperatives/agreements'

      get 'remittance', on: :member
      get 'coop_members', on: :member
      resources :group_remits, only: [:index]
      resources :lppi_group_remits, only: [:index]
    end
  end


  # API FOR AGENTS

  namespace :api do
   namespace :life do
     resources :agent_sales, only: [] do
       collection do
         get :monthly_sales
       end
     end

     get 'agent_targets', to: 'agent_targets#show'
   end
 end

  post '/update_selected_year', to: 'dashboards#update_selected_year'



  # resources :coop_users
  # resources :employees
  resources :benefits
  get 'pages/home'
  get 'pages/coso'
  get 'pages/president'
  get 'pages/coop'
  get 'pages/find_graph'
  get 'update_charts', to: 'pages#update_charts', as: 'update_charts'
  get 'select_charts', to: 'pages#select_charts', as: 'select_charts'
  get 'update_prem_annum', to: 'pages#update_prem_annum', as: 'update_prem_annum'
  # get "/pages/modals/modal_charts", to: "pages#modal_charts", as: "modal_charts"
  get 'modal_charts', to: 'pages#modal_charts', as: 'modal_charts'
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  get '/progress', to: 'progress#show'
  get '/progress/update', to: 'progress#update'

  # * Coop Module
  namespace :coop do
    get 'dashboard', to: 'dashboard#index'
  end

  resources :cooperatives do
    get :selected, on: :member
    get :select_agreement, on: :member
    get :details, on: :member
    get :get_plan, on: :member
    get :reindex, on: :collection
  end
  resources :coop_banks
  resources :coop_branches

  resources :members do
    collection do
      post :import
      get :search
      get :reindex
    end
    get :show_coverages, on: :member
    get :show_aggregate_loans, on: :member
  end

  resources :coop_members do
    get :selected, on: :member
    get :member_agreements, on: :member
    get :show_insurance, on: :member
    get :find_member, on: :member
    get :show_aggregate_loans, on: :member
  end

  resources :denied_enrollees, only: [:index] do
    # routes for deleting all denied enrolle
    delete :destroy_all, on: :collection
  end

  resources :coop_agreements do
    post :migrate, on: :member
    resources :group_remits do
      get :destroy_batches, on: :member  # Add this line to define the custom delete route
      post :save_lppi_remit, on: :member  # <-- change `get` to `post`
      post :undo_save_lppi_remit, on: :member  # ← Add this line
      resources :remittances, only: [:index]
    end
  end

  resources :group_remits do
    resources :remarks, controller: 'group_remit/remarks'
    get 'denied_members', to: 'denied_members#index'
    get 'download_csv', to: 'denied_members#download_csv'
    delete 'destroy_all', to: 'denied_members#destroy_all'
    delete :detach_ar, on: :member

    get :submit, on: :member
    get :renewal, on: :member
    get :gyrt_summary, on: :member
    get :for_ors, on: :collection
    get :mis_return, on: :member
    get :und_return, on: :member
    get :tracking, on: :collection

    resources :batches do
      get :health_dec, on: :member
      get :modal_remarks, on: :member
      post :mis_health_dec, on: :member
      post :save_coop_remit

      # get :revert, on: :member
      post :approve, on: :member
      post :revert, on: :member
      post :reconsider, on: :member
      collection do
        post :import
        get :approve_all
        get :all_health_decs
        get :approve_all_without_checking
      end
      # get :approve_selected, on: :collection
      # get :approve_all, on: :collection
      resources :batch_health_decs, as: 'health_declarations'
      resources :dependent_health_decs, as: 'dep_health_declarations'
      resources :batch_dependents, as: 'dependents' do
        get :health_dec, on: :member
        post :approve, on: :member
        post :revert, on: :member
        collection do
          get :show_all
        end
      end
      resources :batch_beneficiaries, as: 'beneficiaries'
      resources :member_dependents do
        collection do
          post :create_beneficiary
          get :new_beneficiary
        end
      end
    end
  end

  resources :health_decs do
    resources :health_dec_subquestions
  end

  namespace :loan_insurance do
    resources :retentions
    resources :loans
    resources :details
    resources :batches do
      get :mis_health_dec, on: :member
      get :remove_unused, on: :member
      get :terminate, on: :member
      get :modal_remarks, on: :member
      get :find_loan, on: :member
      get :adjusted, on: :member
      post :accept_adjustment, on: :member
      post :cancel_coverage, on: :member
      post :remove_subrate, on: :member
      get :adjustments, on: :member
      get :edit_birthdate, on: :member
      patch :update_birthdate, on: :member
      get :cancel_md, on: :member
      post :reconsider, on: :member
      post :approve, on: :member
      post :revert, on: :member
      post :notify, on: :member
      get :req_payment_form, on: :member
      post :request_payment, on: :member
      collection do
        get :approve_all
        get :approve_all_without_checking
        get :filtered_batches
        post :add_remarks
      end

      member do
        get :show_unuse_batch, as: 'unuse_batch'

      end

      collection do
        post :import
      end

    end

    resources :group_remits do
      get :submit, on: :member
      get :edit_or, on: :member
      get :mis_return, on: :member
      get :recompute, on: :member

      get :sii_index, on: :collection
      get 'lppi_summary', on: :member
      post :revert_selected, on: :member
      post :deny_selected, on: :member
      get :destroy_batches, on: :member

      get :new_deposit, on: :member
      post :create_deposit, on: :member
      get :show_deposits, on: :member
      delete :destroy_deposit, on: :member
      delete :detach_ar, on: :member



    end

    resources :rates do
      post :change_status, on: :member
      resources :riders
    end

    resources :history, only: [:index]
  end

  get 'insurance/accept', as: 'accept_insurance'
  get 'insurance/terminate', as: 'terminate_insurance'

  # * Finance Module Routes
  # accounting
  resources :linked_pfrs_accounts

  namespace :accounting do
    resources :account_beginning_balances
    resources :debit_advices do
      get :new_receipt, on: :member
      post :upload_receipt, on: :member
      get :download, on: :member
    end

    resources :journals do
      get :download, on: :member
      get :for_approval_index, on: :collection
      # get :for_jv, on: :collection
      get :requests, on: :collection
    end

    resources :checks do
      # get :for_approval_index, on: :collection
      get :claimable, on: :member
      # get :cancel, on: :member
      resources :business_checks, as: 'business'
      get :requests, on: :collection
      resources :remarks
      get :download, on: :member
      get :print, on: :member
    end

    resources :general_disbursement_book, only: %i[index] do
      get :pdf, on: :collection
    end

    resources :journal_book, only: %i[index] do
      get :pdf, on: :collection
    end

    resources :receipt_book, only: %i[index] do
      get :pdf, on: :collection
    end

    resources :voucher_requests, only: %i[index show]

    get 'dashboard', to: 'dashboard#index'
    get 'home', to: 'dashboard#home'
    get 'for_approval', to: 'dashboard#for_approval'
  end

  resources :payees

  # treasury
  namespace :treasury do
    resources :sub_accounts
    resources :payment_types
    resources :business_checks, as: 'checks', path: 'checks', only: %w[index edit update] do
      get :requests, on: :collection
      get :search, on: :collection
      get :print, on: :member
      get :update_status, on: :member
    end

    # resources :payments
    resources :cashier_entries do
      get :print, on: :member
      get :download, on: :member
      patch :cancel, on: :member
      get :for_approval_index, on: :collection
      post :get_coop_branch_and_plan, on: :collection
      get :commission_breakdown, on: :member
      # get :autofill, on: :member
      resources :remarks, controller: 'cashier_entry_remarks'
    end

    resources :accounts do
      get :show_report, on: :collection
      get :show_pdf, on: :collection
    end

    get 'dashboard', to: 'dashboard#index'
    get 'for_approval', to: 'dashboard#for_approval'

    resources :debit_advices, only: %i[index]

    resources :reports do
      get :production_report, on: :collection
      get :deposits_summary, on: :collection
      get :bank_deposit, on: :member
      get :collection_index, on: :collection
      get :collection_per_agent, on: :collection
      get :collection_per_plan, on: :collection
      get :receivables, on: :collection
      get :aged_receivables, on: :collection
      get :cancelled_checks, on: :collection
      get :cancelled_receipts, on: :collection
      get :cancelled_invoices, on: :collection
    end
  end

  resources :payments, only: %i[index create show] do
    resources :entries, controller: 'payments/entries' do
      get :cancel, on: :member
    end

    resources :remarks, controller: 'payments/remarks'
  end

  resources :treasury_cashier_entries, as: 'entries', path: 'entries' , controller: 'treasury/cashier_entries' do
    resources :general_ledgers, as: 'ledgers', path: 'ledger' do
      get :post, on: :collection
      get :for_approval, on: :collection
      get :autofill, on: :collection
    end

    resources :billing_statements, as: 'bills', controller: 'treasury/billing_statements'
  end

  # * Audit Module Routes
  namespace :audit do
    get 'dashboard', to: 'dashboard#index'

    resources :for_audits do
      get :approve, on: :member
    end
  end

  # * Underwriting Module Routes
  resources :user_levels
  resources :authority_levels



  resources :underwriting_routes
  resources :batch_remarks do
    get :form_md, on: :member
    post :accept_adjustment, on: :member
  end
  resources :dependent_remarks

  resources :process_remarks do
    get :view_all, on: :collection
  end

  resources :process_coverages do
    get :refund, on: :member
    get :approve_batch, on: :member
    get :approve_dependent, on: :member
    get :deny_batch, on: :member
    get :pending_batch, on: :member
    get :revert_batch, on: :member
    get :adjust_lppi_cov, on: :member
    post :update_batch_cov, on: :member
    get :set_premium_batch, on: :member
    get :refund_form, on: :member
    post :update_batch_prem, on: :member
    get :approve, on: :member
    get :deny, on: :member
    get :reassess, on: :member
    get :reprocess, on: :member
    get :modal_remarks, on: :member
    get :psheet, on: :member
    get :letters, on: :member
    get :cov_list, on: :collection
    get :reindex, on: :collection
    get :substandard_batches, on: :collection
    patch :update_batch_selected, on: :collection
    patch :set_group_pc, on: :collection
    patch :branch_transfer, on: :member
    patch :submit_for_invoice, on: :member
    get :transfer_form, on: :member
    get :recompute, on: :member
    get :transfer_to_md, on: :member
    get :und, on: :collection
    get :gen_csv, on: :collection
    get :set_processor, on: :member
    get :search, on: :collection
    get :edit_collection_receipt, on: :member
    patch :recompute_coop_sf, on: :member
    patch :add_collection_receipt, on: :member
    
  end

  get 'product_csv', to: 'process_coverages#product_csv'
  get 'download_csv', to: 'dashboards#download_csv'
  get 'ri_csv', to: 'reinsurances#ri_csv'
  get 'download', to: 'process_coverages#download'


  # * MIS module routes
  namespace :mis do
    get 'dashboard', to: 'dashboard#index'
    get 'cooperatives', to: 'cooperatives#index'
    get 'view_ors', to: 'dashboard#view_ors'
    get 'user_ors', to: 'dashboard#user_ors'

    resources :members, only: [:index, :show]
  end

  # * Authentication Routes
  devise_for :admin_users, ActiveAdmin::Devise.config
  ActiveAdmin.routes(self)

  devise_for :users, controllers: {
    registrations: 'users/registrations'
  }

  devise_scope :user do
    authenticated :user do
      root 'application#root', as: :authenticated_root
    end

    unauthenticated do
      root 'devise/sessions#new', as: :unauthenticated_root
    end
  end

  authenticate :user, -> (u) { u.admin? } do
    mount Sidekiq::Web => '/sidekiq'
  end

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Defines the root path route ("/")
  # root "articles#index"

  # * Reports Module Routes
  namespace :reports do
    resources :accounts, only: [:index, :show] do
      get :trial_balance, on: :collection
    end
  end

  # if Rails.env.development?
  #   mount LetterOpenerWeb::Engine, at: "/letter_opener"
  # end

  resources :reports, only: [:index] do
    get :status, on: :member
  end

  # Update of Reference Receipt Group Remits Amount
  resources :reference_receipt_group_remits, only: [:update]


end
