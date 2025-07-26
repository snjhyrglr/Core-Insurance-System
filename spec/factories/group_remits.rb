FactoryBot.define do
  factory :group_remit do
    sequence(:name) { |n| "Test Group Remit #{n}" }
    sequence(:description) { |n| "Test group remit description #{n}" }
    sequence(:official_receipt) { |n| "OR#{n.to_s.rjust(6, '0')}" }

    effectivity_date { Date.current }
    expiry_date { Date.current + 1.year }
    terms { 12 }
    status { :pending }
    refund_status { :unrefunded }

    gross_premium { 100000.00 }
    net_premium { 90000.00 }
    coop_commission { 5000.00 }
    agent_commission { 5000.00 }

    mis_entry { false }
    refunded { false }
    is_old_process { true }

    or_date { Date.current }
    approved_premium { 90000.00 }

    association :agreement
    association :coop_branch
    association :anniversary
    association :creator, factory: :user

    trait :batch_remit do
      type { 'BatchRemit' }
    end

    trait :loan_remit do
      type { 'LoanInsurance::GroupRemit' }
    end

    trait :remittance do
      type { 'Remittance' }
    end

    trait :pending do
      status { :pending }
    end

    trait :under_review do
      status { :under_review }
    end

    trait :for_payment do
      status { :for_payment }
    end

    trait :payment_verification do
      status { :payment_verification }
    end

    trait :paid do
      status { :paid }
    end

    trait :for_renewal do
      status { :for_renewal }
    end

    trait :expired do
      status { :expired }
    end

    trait :with_pending_members do
      status { :with_pending_members }
    end

    trait :with_substandard_members do
      status { :with_substandard_members }
    end

    trait :reupload_payment do
      status { :reupload_payment }
    end

    trait :deleted do
      status { :deleted }
    end

    trait :unrefunded do
      refund_status { :unrefunded }
    end

    trait :ready_for_refund do
      refund_status { :ready_for_refund }
    end

    trait :refunded do
      refund_status { :refunded }
      refunded { true }
    end

    trait :mis_entry do
      mis_entry { true }
    end

    trait :old_process do
      is_old_process { true }
    end

    trait :new_process do
      is_old_process { false }
    end

    trait :with_batches do
      after(:create) do |group_remit|
        create_list(:batch, 3, group_remits: [group_remit])
      end
    end

    trait :with_loan_batches do
      after(:create) do |group_remit|
        create_list(:loan_insurance_batch, 3, group_remit: group_remit)
      end
    end

    trait :with_payments do
      after(:create) do |group_remit|
        create_list(:payment, 2, payable: group_remit)
      end
    end

    trait :with_cashier_entries do
      after(:create) do |group_remit|
        create_list(:treasury_cashier_entry, 2, entriable: group_remit)
      end
    end

    trait :with_process_coverage do
      after(:create) do |group_remit|
        create(:process_coverage, group_remit: group_remit)
      end
    end

    trait :with_progress_tracker do
      after(:create) do |group_remit|
        create(:progress_tracker, trackable: group_remit)
      end
    end

    trait :with_remarks do
      after(:create) do |group_remit|
        create_list(:remark, 2, remarkable: group_remit)
      end
    end

    trait :with_denied_members do
      after(:create) do |group_remit|
        create_list(:denied_member, 2, group_remit: group_remit)
      end
    end

    trait :with_transmittal do
      after(:create) do |group_remit|
        create(:transmittal_or, transmittable: group_remit)
      end
    end

    trait :complete do
      with_batches
      with_payments
      with_cashier_entries
      with_process_coverage
      with_progress_tracker
      with_remarks
    end
  end
end
