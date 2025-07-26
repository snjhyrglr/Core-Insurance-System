FactoryBot.define do
  factory :batch do
    sequence(:first_name) { |n| "John#{n}" }
    sequence(:last_name) { |n| "Doe#{n}" }
    sequence(:middle_name) { |n| "M#{n}" }

    age { 30 }
    gender { 'M' }
    civil_status { 'Single' }
    nationality { 'Filipino' }

    effectivity_date { Date.current }
    expiry_date { Date.current + 1.year }
    terms { 12 }

    status { :recent }
    insurance_status { :pending }
    payment_category { :regular }

    premium { 10000.00 }
    system_premium { 10000.00 }
    coop_sf_amount { 500.00 }
    agent_sf_amount { 500.00 }
    unused { 0.00 }

    loan_amount { 100000.00 }
    rate { 0.50 }

    valid_health_dec { false }

    association :coop_member
    association :member
    association :agreement_benefit
    association :invoice, factory: :treasury_cashier_entry
    association :creator, factory: :user
    association :editor, factory: :user

    trait :recent do
      status { :recent }
    end

    trait :renewal do
      status { :renewal }
    end

    trait :transferred do
      status { :transferred }
    end

    trait :reinstated do
      status { :reinstated }
    end

    trait :for_reconsideration do
      status { :for_reconsideration }
    end

    trait :reloan do
      status { :reloan }
    end

    trait :terminated do
      status { :terminated }
    end

    trait :expired do
      status { :expired }
    end

    trait :migrated do
      status { :migrated }
    end

    trait :approved do
      insurance_status { :approved }
    end

    trait :denied do
      insurance_status { :denied }
    end

    trait :pending do
      insurance_status { :pending }
    end

    trait :for_review do
      insurance_status { :for_review }
    end

    trait :md_recom do
      insurance_status { :md_recom }
    end

    trait :encoded do
      insurance_status { :encoded }
    end

    trait :with_discrepancy do
      insurance_status { :with_discrepancy }
    end

    trait :reconsidered do
      insurance_status { :reconsidered }
    end

    trait :regular_payment do
      payment_category { :regular }
    end

    trait :under_payment do
      payment_category { :under_payment }
    end

    trait :over_payment do
      payment_category { :over_payment }
    end

    trait :male do
      gender { 'M' }
    end

    trait :female do
      gender { 'F' }
    end

    trait :single do
      civil_status { 'Single' }
    end

    trait :married do
      civil_status { 'Married' }
    end

    trait :widowed do
      civil_status { 'Widowed' }
    end

    trait :divorced do
      civil_status { 'Divorced' }
    end

    trait :young do
      age { 25 }
    end

    trait :middle_aged do
      age { 45 }
    end

    trait :senior do
      age { 65 }
    end

    trait :high_premium do
      premium { 50000.00 }
      system_premium { 50000.00 }
      coop_sf_amount { 2500.00 }
      agent_sf_amount { 2500.00 }
    end

    trait :low_premium do
      premium { 5000.00 }
      system_premium { 5000.00 }
      coop_sf_amount { 250.00 }
      agent_sf_amount { 250.00 }
    end

    trait :with_health_dec do
      valid_health_dec { true }
    end

    trait :with_dependents do
      after(:create) do |batch|
        create_list(:batch_dependent, 2, batch: batch)
      end
    end

    trait :with_beneficiaries do
      after(:create) do |batch|
        create_list(:batch_beneficiary, 2, batch: batch)
      end
    end

    trait :with_health_decs do
      after(:create) do |batch|
        create_list(:batch_health_dec, 2, healthdecable: batch)
      end
    end

    trait :with_remarks do
      after(:create) do |batch|
        create_list(:batch_remark, 2, remarkable: batch)
      end
    end

    trait :with_reserve_batches do
      after(:create) do |batch|
        create_list(:actuarial_reserve_batch, 2, batchable: batch)
      end
    end

    trait :with_adjusted_coverages do
      after(:create) do |batch|
        create_list(:adjusted_coverage, 2, coverageable: batch)
      end
    end

    trait :with_notifications do
      after(:create) do |batch|
        create_list(:notification, 2, notifiable: batch)
      end
    end

    trait :with_coverage_notifications do
      after(:create) do |batch|
        create_list(:coverage_notification, 2, coverageable: batch)
      end
    end

    trait :with_group_remits do
      after(:create) do |batch|
        create_list(:group_remit, 2) do |group_remit|
          batch.group_remits << group_remit
        end
      end
    end

    trait :complete do
      with_dependents
      with_beneficiaries
      with_health_decs
      with_remarks
      with_group_remits
    end
  end
end
