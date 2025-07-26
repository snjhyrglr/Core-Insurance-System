FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { 'Password123!' }
    password_confirmation { 'Password123!' }

    rank { :rank_and_file }
    admin { false }
    approved { true }

    association :userable, factory: :employee

    trait :employee do
      association :userable, factory: :employee
    end

    trait :coop_user do
      association :userable, factory: :coop_user
    end

    trait :agent do
      association :userable, factory: :agent
    end

    trait :rank_and_file do
      rank { :rank_and_file }
    end

    trait :analyst do
      rank { :analyst }
    end

    trait :head do
      rank { :head }
    end

    trait :senior_officer do
      rank { :senior_officer }
    end

    trait :medical_director do
      rank { :medical_director }
    end

    trait :branch_head do
      rank { :branch_head }
    end

    trait :life_ops_head do
      rank { :life_ops_head }
    end

    trait :admin do
      admin { true }
    end

    trait :not_admin do
      admin { false }
    end

    trait :approved do
      approved { true }
    end

    trait :not_approved do
      approved { false }
    end

    trait :with_user_levels do
      after(:create) do |user|
        create_list(:user_level, 2, user: user)
      end
    end

    trait :with_remarks do
      after(:create) do |user|
        create_list(:remark, 2, user: user)
      end
    end

    trait :with_transmittals do
      after(:create) do |user|
        create_list(:transmittal, 2, user: user)
      end
    end

    trait :with_claim_remarks do
      after(:create) do |user|
        create_list(:claim_remark, 2, user: user)
      end
    end

    trait :with_read_messages do
      after(:create) do |user|
        create_list(:read_message, 2, user: user)
      end
    end

    trait :with_batch_remarks do
      after(:create) do |user|
        create_list(:batch_remark, 2, user: user)
      end
    end

    trait :with_created_agreements do
      after(:create) do |user|
        create_list(:agreement, 2, creator: user)
      end
    end

    trait :with_edited_agreements do
      after(:create) do |user|
        create_list(:agreement, 2, editor: user)
      end
    end

    trait :with_reports do
      after(:create) do |user|
        create_list(:report, 2, user: user)
      end
    end

    trait :with_progress_tracker do
      after(:create) do |user|
        create(:progress_tracker, trackable: user)
      end
    end

    trait :complete do
      with_user_levels
      with_remarks
      with_transmittals
      with_claim_remarks
      with_read_messages
      with_batch_remarks
      with_created_agreements
      with_edited_agreements
      with_reports
      with_progress_tracker
    end

    # Employee-specific traits
    trait :employee_accountant do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 11)
      end
    end

    trait :employee_mis do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 15)
      end
    end

    trait :employee_claims do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 19)
      end
    end

    trait :employee_underwriting do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 17)
      end
    end

    trait :employee_auditor do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 27)
      end
    end

    trait :employee_treasurer do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 26)
      end
    end

    trait :employee_admin_marketing do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 28)
      end
    end

    trait :employee_branch_head do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 16)
      end
    end

    trait :employee_coso do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 13)
      end
    end

    trait :employee_csa do
      employee
      after(:create) do |user|
        user.userable.update!(department_id: 22)
      end
    end
  end
end
