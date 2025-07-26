require 'rails_helper'

RSpec.describe User, type: :model do
  let(:employee) { create(:employee) }
  let(:coop_user) { create(:coop_user) }

  let(:user) do
    create(:user,
      userable: employee,
      email: 'test@example.com',
      password: 'Password123!',
      rank: :analyst,
      admin: false,
      approved: true
    )
  end

  describe 'devise modules' do
    it 'includes devise modules' do
      expect(User.devise_modules).to include(:database_authenticatable, :registerable, :recoverable, :rememberable, :validatable, :trackable)
    end
  end

  describe 'associations' do
    it { should belong_to(:userable) }
    it { should have_many(:user_levels) }
    it { should have_many(:authority_levels).through(:user_levels) }
    it { should have_many(:dependent_remarks) }
    it { should have_many(:transmittals) }
    it { should have_many(:remarks).dependent(:destroy) }
    it { should have_one(:progress_tracker).dependent(:destroy) }
    it { should have_many(:claim_remarks) }
    it { should have_many(:read_messages) }
    it { should have_many(:read_messages).through(:read_messages) }
    it { should have_many(:batch_remarks) }
    it { should have_many(:created_agreements) }
    it { should have_many(:edited_agreements) }
    it { should have_many(:reports) }
  end

  describe 'enums' do
    it { should define_enum_for(:rank).with_values(
      rank_and_file: 0,
      analyst: 1,
      head: 2,
      senior_officer: 3,
      medical_director: 4,
      branch_head: 5,
      life_ops_head: 6
    ) }
  end

  describe 'attributes' do
    it 'has admin attribute with default false' do
      expect(user.admin).to be false
    end

    it 'has approved attribute with default false' do
      new_user = User.new
      expect(new_user.approved).to be false
    end
  end

  describe 'constants' do
    it 'defines RANKS' do
      expected_ranks = [
        ['Analyst', 1],
        ['Head', 2],
        ['Senior Officer', 3],
        ['Medical Director', 4],
        ['Branch Head', 5],
        ['Life Ops Head', 6]
      ]
      expect(User::RANKS).to eq(expected_ranks)
    end
  end

  describe 'validations' do
    it 'validates password complexity' do
      user.password = 'weak'
      expect(user).not_to be_valid
      expect(user.errors[:password]).to be_present
    end
  end

  describe 'delegations' do
    it 'delegates initials_name to userable' do
      expect(user).to respond_to(:initials_name)
    end
  end

  describe 'instance methods' do
    describe '#unread_messages' do
      context 'when userable is Employee' do
        before do
          user.userable = employee
        end

        it 'returns unread messages for employee' do
          expect(user.unread_messages).to be_a(ActiveRecord::Relation)
        end
      end

      context 'when userable is CoopUser' do
        before do
          user.userable = coop_user
        end

        it 'returns unread messages for coop user' do
          expect(user.unread_messages).to be_a(ActiveRecord::Relation)
        end
      end
    end

    describe '#to_s' do
      it 'delegates to userable' do
        expect(user.to_s).to eq(user.userable.to_s)
      end
    end

    describe '#user_id' do
      it 'returns the user id' do
        expect(user.user_id).to eq(user.id)
      end
    end

    describe '#get_fullname' do
      it 'returns formatted full name' do
        employee.last_name = 'Doe'
        employee.first_name = 'John'
        expect(user.get_fullname).to eq('Doe, John')
      end
    end

    describe '#active_for_authentication?' do
      context 'when approved' do
        before do
          user.approved = true
        end

        it 'returns true' do
          expect(user.active_for_authentication?).to be true
        end
      end

      context 'when not approved' do
        before do
          user.approved = false
        end

        it 'returns false' do
          expect(user.active_for_authentication?).to be false
        end
      end
    end

    describe '#is_branch_head?' do
      context 'when user is branch head' do
        before do
          user.userable = create(:employee, department_id: 16)
        end

        it 'returns true' do
          expect(user.is_branch_head?).to be true
        end
      end

      context 'when user is not branch head' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_branch_head?).to be false
        end
      end

      context 'when user is not employee' do
        before do
          user.userable = coop_user
        end

        it 'returns false' do
          expect(user.is_branch_head?).to be false
        end
      end
    end

    describe '#is_coso?' do
      context 'when user is COSO (department 13)' do
        before do
          user.userable = create(:employee, department_id: 13)
        end

        it 'returns true' do
          expect(user.is_coso?).to be true
        end
      end

      context 'when user is COSO (department 32)' do
        before do
          user.userable = create(:employee, department_id: 32)
        end

        it 'returns true' do
          expect(user.is_coso?).to be true
        end
      end

      context 'when user is not COSO' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_coso?).to be false
        end
      end
    end

    describe '#is_accountant?' do
      context 'when user is accountant' do
        before do
          user.userable = create(:employee, department_id: 11)
        end

        it 'returns true' do
          expect(user.is_accountant?).to be true
        end
      end

      context 'when user is not accountant' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_accountant?).to be false
        end
      end
    end

    describe '#is_employee?' do
      context 'when userable is Employee' do
        before do
          user.userable = employee
        end

        it 'returns true' do
          expect(user.is_employee?).to be true
        end
      end

      context 'when userable is CoopUser' do
        before do
          user.userable = coop_user
        end

        it 'returns false' do
          expect(user.is_employee?).to be false
        end
      end
    end

    describe '#is_agent?' do
      context 'when userable is Agent' do
        before do
          user.userable = create(:agent)
        end

        it 'returns true' do
          expect(user.is_agent?).to be true
        end
      end

      context 'when userable is Employee' do
        before do
          user.userable = employee
        end

        it 'returns false' do
          expect(user.is_agent?).to be false
        end
      end
    end

    describe '#is_admin_marketing?' do
      context 'when user is admin marketing' do
        before do
          user.userable = create(:employee, department_id: 28)
        end

        it 'returns true' do
          expect(user.is_admin_marketing?).to be true
        end
      end

      context 'when user is not admin marketing' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_admin_marketing?).to be false
        end
      end
    end

    describe '#is_treasurer?' do
      context 'when user is treasurer' do
        before do
          user.userable = create(:employee, department_id: 26)
        end

        it 'returns true' do
          expect(user.is_treasurer?).to be true
        end
      end

      context 'when user is not treasurer' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_treasurer?).to be false
        end
      end
    end

    describe '#is_mis?' do
      context 'when user is MIS (department 22)' do
        before do
          user.userable = create(:employee, department_id: 22)
        end

        it 'returns true' do
          expect(user.is_mis?).to be true
        end
      end

      context 'when user is MIS (department 15)' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns true' do
          expect(user.is_mis?).to be true
        end
      end

      context 'when user is not MIS' do
        before do
          user.userable = create(:employee, department_id: 20)
        end

        it 'returns false' do
          expect(user.is_mis?).to be false
        end
      end
    end

    describe '#is_claims?' do
      context 'when user is claims' do
        before do
          user.userable = create(:employee, department_id: 19)
        end

        it 'returns true' do
          expect(user.is_claims?).to be true
        end
      end

      context 'when user is not claims' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_claims?).to be false
        end
      end
    end

    describe '#is_csa?' do
      context 'when user is CSA' do
        before do
          user.userable = create(:employee, department_id: 22)
        end

        it 'returns true' do
          expect(user.is_csa?).to be true
        end
      end

      context 'when user is not CSA' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_csa?).to be false
        end
      end
    end

    describe '#is_und?' do
      context 'when user is underwriting' do
        before do
          user.userable = create(:employee, department_id: 17)
        end

        it 'returns true' do
          expect(user.is_und?).to be true
        end
      end

      context 'when user is not underwriting' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_und?).to be false
        end
      end
    end

    describe '#is_auditor?' do
      context 'when user is auditor' do
        before do
          user.userable = create(:employee, department_id: 27)
        end

        it 'returns true' do
          expect(user.is_auditor?).to be true
        end
      end

      context 'when user is not auditor' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.is_auditor?).to be false
        end
      end
    end

    describe '#is_coop_user?' do
      context 'when userable is CoopUser' do
        before do
          user.userable = coop_user
        end

        it 'returns true' do
          expect(user.is_coop_user?).to be true
        end
      end

      context 'when userable is Employee' do
        before do
          user.userable = employee
        end

        it 'returns false' do
          expect(user.is_coop_user?).to be false
        end
      end
    end

    describe '#admin_marketing?' do
      context 'when user is admin marketing' do
        before do
          user.userable = create(:employee, department_id: 28)
        end

        it 'returns true' do
          expect(user.admin_marketing?).to be true
        end
      end

      context 'when user is not admin marketing' do
        before do
          user.userable = create(:employee, department_id: 15)
        end

        it 'returns false' do
          expect(user.admin_marketing?).to be false
        end
      end
    end

    describe '#get_und_authority_level' do
      let(:authority_level) { create(:authority_level, entry_type: :underwriting, maxAmount: 100000) }
      let!(:user_level) { create(:user_level, user: user, authority_level: authority_level, active: true) }

      it 'returns underwriting authority level max amount' do
        expect(user.get_und_authority_level).to eq(100000)
      end
    end

    describe '#get_claims_authority_level' do
      let(:authority_level) { create(:authority_level, entry_type: :claim, maxAmount: 50000) }
      let!(:user_level) { create(:user_level, user: user, authority_level: authority_level, active: true) }

      it 'returns claims authority level max amount' do
        expect(user.get_claims_authority_level).to eq(50000)
      end
    end

    describe '#get_claims_authority_level_only' do
      let(:authority_level) { create(:authority_level, entry_type: :claim) }
      let!(:user_level) { create(:user_level, user: user, authority_level: authority_level, active: true) }

      it 'returns claims authority level' do
        expect(user.get_claims_authority_level_only).to eq(authority_level)
      end
    end

    describe '#name_email_placeholder' do
      it 'returns userable and email' do
        expect(user.name_email_placeholder).to eq("#{user.userable} - #{user.email}")
      end
    end

    describe '#password_complexity' do
      context 'when password is blank' do
        before do
          user.password = nil
        end

        it 'does not add errors' do
          user.password_complexity
          expect(user.errors[:password]).to be_empty
        end
      end

      context 'when password is too short' do
        before do
          user.password = 'weak'
        end

        it 'adds complexity error' do
          user.password_complexity
          expect(user.errors[:password]).to be_present
        end
      end

      context 'when password meets complexity requirements' do
        before do
          user.password = 'StrongPassword123!'
        end

        it 'does not add errors' do
          user.password_complexity
          expect(user.errors[:password]).to be_empty
        end
      end
    end
  end

  describe 'class methods' do
    describe '.get_encoder' do
      it 'returns userable for given id' do
        encoder = User.get_encoder(user.id)
        expect(encoder).to eq(user.userable)
      end
    end
  end

  describe 'ransackable attributes' do
    it 'includes custom attributes' do
      expect(User.ransackable_attributes).to include('userable', 'agreement_benefit_id', 'agreement_id')
    end
  end

  describe 'ransackable associations' do
    it 'includes custom associations' do
      expect(User.ransackable_associations).to include('userable')
    end
  end
end
