FactoryBot.define do
  factory :employee do
    sequence(:first_name) { |n| "Employee#{n}" }
    sequence(:last_name) { |n| "Doe#{n}" }
    sequence(:middle_name) { |n| "M#{n}" }
    sequence(:employee_id) { |n| "EMP#{n.to_s.rjust(6, '0')}" }

    birth_date { Date.new(1990, 1, 1) }
    gender { 'M' }
    civil_status { 'Single' }
    nationality { 'Filipino' }

    contact_no { '09123456789' }
    email { 'employee@example.com' }
    address { '123 Employee Street' }

    hire_date { Date.current - 1.year }
    status { :active }

    association :department
    association :branch
    association :team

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

    trait :active do
      status { :active }
    end

    trait :inactive do
      status { :inactive }
    end

    trait :terminated do
      status { :terminated }
    end

    trait :young do
      birth_date { Date.new(1995, 1, 1) }
    end

    trait :middle_aged do
      birth_date { Date.new(1985, 1, 1) }
    end

    trait :senior do
      birth_date { Date.new(1975, 1, 1) }
    end

    # Department-specific traits
    trait :accounting_department do
      after(:create) do |employee|
        employee.update!(department_id: 11)
      end
    end

    trait :mis_department do
      after(:create) do |employee|
        employee.update!(department_id: 15)
      end
    end

    trait :claims_department do
      after(:create) do |employee|
        employee.update!(department_id: 19)
      end
    end

    trait :underwriting_department do
      after(:create) do |employee|
        employee.update!(department_id: 17)
      end
    end

    trait :auditor_department do
      after(:create) do |employee|
        employee.update!(department_id: 27)
      end
    end

    trait :treasurer_department do
      after(:create) do |employee|
        employee.update!(department_id: 26)
      end
    end

    trait :admin_marketing_department do
      after(:create) do |employee|
        employee.update!(department_id: 28)
      end
    end

    trait :branch_head_department do
      after(:create) do |employee|
        employee.update!(department_id: 16)
      end
    end

    trait :coso_department do
      after(:create) do |employee|
        employee.update!(department_id: 13)
      end
    end

    trait :csa_department do
      after(:create) do |employee|
        employee.update!(department_id: 22)
      end
    end

    trait :with_emp_agreements do
      after(:create) do |employee|
        create_list(:emp_agreement, 2, employee: employee)
      end
    end

    trait :with_emp_approvers do
      after(:create) do |employee|
        create_list(:emp_approver, 2, employee: employee)
      end
    end

    trait :with_employee_teams do
      after(:create) do |employee|
        create_list(:employee_team, 2, employee: employee)
      end
    end

    trait :complete do
      with_emp_agreements
      with_emp_approvers
      with_employee_teams
    end
  end
end
