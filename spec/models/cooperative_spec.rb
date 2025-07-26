require 'rails_helper'

RSpec.describe Cooperative, type: :model do
  let(:geo_region) { create(:geo_region) }
  let(:geo_province) { create(:geo_province) }
  let(:geo_municipality) { create(:geo_municipality) }

  let(:cooperative) do
    create(:cooperative,
      name: 'Test Cooperative',
      acronym: 'TEST',
      geo_region: geo_region,
      geo_province: geo_province,
      geo_municipality: geo_municipality,
      address: '123 Test Street',
      contact_no: '09123456789',
      email: 'test@coop.com',
      status: :active
    )
  end

  describe 'associations' do
    it { should belong_to(:geo_region).optional }
    it { should belong_to(:geo_province).optional }
    it { should belong_to(:geo_municipality).optional }

    it { should have_many(:agreements).dependent(:destroy) }
    it { should have_many(:coop_branches).dependent(:destroy) }
    it { should have_many(:coop_members).dependent(:destroy) }
    it { should have_many(:coop_banks).dependent(:destroy) }
    it { should have_many(:coop_users).dependent(:destroy) }
    it { should have_many(:denied_members).dependent(:destroy) }
    it { should have_many(:group_remits).through(:agreements) }
    it { should have_many(:process_coverages).through(:group_remits) }
    it { should have_many(:batches).through(:coop_members) }
    it { should have_many(:claims).dependent(:destroy) }
    it { should have_many(:gyrt_proposals).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:acronym) }
    it { should validate_uniqueness_of(:acronym) }
  end

  describe 'enums' do
    it { should define_enum_for(:status).with_values(
      active: 0,
      inactive: 1,
      suspended: 2
    ) }
  end

  describe 'scopes' do
    let!(:active_coop) { create(:cooperative, status: :active) }
    let!(:inactive_coop) { create(:cooperative, status: :inactive) }
    let!(:suspended_coop) { create(:cooperative, status: :suspended) }

    describe '.active' do
      it 'returns only active cooperatives' do
        expect(Cooperative.active).to include(active_coop)
        expect(Cooperative.active).not_to include(inactive_coop, suspended_coop)
      end
    end

    describe '.inactive' do
      it 'returns only inactive cooperatives' do
        expect(Cooperative.inactive).to include(inactive_coop)
        expect(Cooperative.inactive).not_to include(active_coop, suspended_coop)
      end
    end

    describe '.suspended' do
      it 'returns only suspended cooperatives' do
        expect(Cooperative.suspended).to include(suspended_coop)
        expect(Cooperative.suspended).not_to include(active_coop, inactive_coop)
      end
    end
  end

  describe 'instance methods' do
    describe '#to_s' do
      it 'returns the cooperative name' do
        expect(cooperative.to_s).to eq('Test Cooperative')
      end
    end

    describe '#full_address' do
      it 'returns complete address' do
        expected_address = "#{cooperative.address}, #{cooperative.geo_municipality&.name}, #{cooperative.geo_province&.name}"
        expect(cooperative.full_address).to eq(expected_address)
      end
    end

    describe '#contact_info' do
      it 'returns contact information' do
        expected_contact = "#{cooperative.contact_no} | #{cooperative.email}"
        expect(cooperative.contact_info).to eq(expected_contact)
      end
    end

    describe '#active?' do
      context 'when status is active' do
        before do
          cooperative.status = :active
        end

        it 'returns true' do
          expect(cooperative.active?).to be true
        end
      end

      context 'when status is inactive' do
        before do
          cooperative.status = :inactive
        end

        it 'returns false' do
          expect(cooperative.active?).to be false
        end
      end
    end

    describe '#inactive?' do
      context 'when status is inactive' do
        before do
          cooperative.status = :inactive
        end

        it 'returns true' do
          expect(cooperative.inactive?).to be true
        end
      end

      context 'when status is active' do
        before do
          cooperative.status = :active
        end

        it 'returns false' do
          expect(cooperative.inactive?).to be false
        end
      end
    end

    describe '#suspended?' do
      context 'when status is suspended' do
        before do
          cooperative.status = :suspended
        end

        it 'returns true' do
          expect(cooperative.suspended?).to be true
        end
      end

      context 'when status is active' do
        before do
          cooperative.status = :active
        end

        it 'returns false' do
          expect(cooperative.suspended?).to be false
        end
      end
    end

    describe '#member_count' do
      let!(:member1) { create(:coop_member, cooperative: cooperative) }
      let!(:member2) { create(:coop_member, cooperative: cooperative) }

      it 'returns the number of members' do
        expect(cooperative.member_count).to eq(2)
      end
    end

    describe '#branch_count' do
      let!(:branch1) { create(:coop_branch, cooperative: cooperative) }
      let!(:branch2) { create(:coop_branch, cooperative: cooperative) }

      it 'returns the number of branches' do
        expect(cooperative.branch_count).to eq(2)
      end
    end

    describe '#agreement_count' do
      let!(:agreement1) { create(:agreement, cooperative: cooperative) }
      let!(:agreement2) { create(:agreement, cooperative: cooperative) }

      it 'returns the number of agreements' do
        expect(cooperative.agreement_count).to eq(2)
      end
    end

    describe '#active_agreements' do
      let!(:active_agreement) { create(:agreement, cooperative: cooperative) }
      let!(:inactive_agreement) { create(:agreement, cooperative: cooperative) }

      before do
        allow(active_agreement).to receive(:active?).and_return(true)
        allow(inactive_agreement).to receive(:active?).and_return(false)
      end

      it 'returns only active agreements' do
        expect(cooperative.active_agreements).to include(active_agreement)
        expect(cooperative.active_agreements).not_to include(inactive_agreement)
      end
    end

    describe '#expired_agreements' do
      let!(:active_agreement) { create(:agreement, cooperative: cooperative) }
      let!(:expired_agreement) { create(:agreement, cooperative: cooperative) }

      before do
        allow(active_agreement).to receive(:expired?).and_return(false)
        allow(expired_agreement).to receive(:expired?).and_return(true)
      end

      it 'returns only expired agreements' do
        expect(cooperative.expired_agreements).to include(expired_agreement)
        expect(cooperative.expired_agreements).not_to include(active_agreement)
      end
    end

    describe '#total_premium' do
      let!(:agreement) { create(:agreement, cooperative: cooperative) }
      let!(:group_remit) { create(:group_remit, agreement: agreement) }
      let!(:batch1) { create(:batch, group_remits: [group_remit], premium: 1000) }
      let!(:batch2) { create(:batch, group_remits: [group_remit], premium: 2000) }

      it 'returns total premium from all batches' do
        expect(cooperative.total_premium).to eq(3000)
      end
    end

    describe '#total_claims' do
      let!(:claim1) { create(:claim, cooperative: cooperative, amount: 5000) }
      let!(:claim2) { create(:claim, cooperative: cooperative, amount: 3000) }

      it 'returns total claims amount' do
        expect(cooperative.total_claims).to eq(8000)
      end
    end

    describe '#claims_ratio' do
      before do
        allow(cooperative).to receive(:total_premium).and_return(10000)
        allow(cooperative).to receive(:total_claims).and_return(2000)
      end

      it 'returns claims to premium ratio' do
        expect(cooperative.claims_ratio).to eq(0.2)
      end
    end

    describe '#average_age' do
      let!(:member1) { create(:coop_member, cooperative: cooperative, age: 25) }
      let!(:member2) { create(:coop_member, cooperative: cooperative, age: 35) }
      let!(:member3) { create(:coop_member, cooperative: cooperative, age: 45) }

      it 'returns average age of members' do
        expect(cooperative.average_age).to eq(35)
      end
    end

    describe '#age_distribution' do
      let!(:young_member) { create(:coop_member, cooperative: cooperative, age: 25) }
      let!(:middle_member) { create(:coop_member, cooperative: cooperative, age: 45) }
      let!(:senior_member) { create(:coop_member, cooperative: cooperative, age: 65) }

      it 'returns age distribution' do
        distribution = cooperative.age_distribution
        expect(distribution).to be_a(Hash)
        expect(distribution.keys).to include('18-30', '31-50', '51+')
      end
    end

    describe '#geographic_distribution' do
      let!(:branch1) { create(:coop_branch, cooperative: cooperative, geo_municipality: geo_municipality) }
      let!(:branch2) { create(:coop_branch, cooperative: cooperative, geo_municipality: geo_municipality) }

      it 'returns geographic distribution' do
        distribution = cooperative.geographic_distribution
        expect(distribution).to be_a(Hash)
      end
    end

    describe '#performance_metrics' do
      it 'returns performance metrics' do
        metrics = cooperative.performance_metrics
        expect(metrics).to be_a(Hash)
        expect(metrics.keys).to include(:member_count, :premium_total, :claims_ratio)
      end
    end
  end

  describe 'ransackable attributes' do
    it 'includes custom attributes' do
      expect(Cooperative.ransackable_attributes).to include('name', 'acronym', 'status')
    end
  end

  describe 'ransackable associations' do
    it 'includes custom associations' do
      expect(Cooperative.ransackable_associations).to include('geo_region', 'geo_province', 'geo_municipality')
    end
  end

  describe 'search functionality' do
    it 'includes searchable attributes' do
      expect(Cooperative).to respond_to(:search)
    end
  end

  describe 'callbacks' do
    describe 'before_save' do
      it 'upcases acronym before saving' do
        cooperative.acronym = 'test'
        cooperative.save
        expect(cooperative.acronym).to eq('TEST')
      end
    end
  end

  describe 'validations' do
    describe 'acronym format' do
      it 'validates acronym format' do
        cooperative.acronym = 'INVALID-ACRONYM'
        expect(cooperative).not_to be_valid
        expect(cooperative.errors[:acronym]).to be_present
      end

      it 'accepts valid acronym format' do
        cooperative.acronym = 'VALID'
        expect(cooperative).to be_valid
      end
    end

    describe 'email format' do
      it 'validates email format' do
        cooperative.email = 'invalid-email'
        expect(cooperative).not_to be_valid
        expect(cooperative.errors[:email]).to be_present
      end

      it 'accepts valid email format' do
        cooperative.email = 'valid@email.com'
        expect(cooperative).to be_valid
      end
    end

    describe 'contact number format' do
      it 'validates contact number format' do
        cooperative.contact_no = '123'
        expect(cooperative).not_to be_valid
        expect(cooperative.errors[:contact_no]).to be_present
      end

      it 'accepts valid contact number format' do
        cooperative.contact_no = '09123456789'
        expect(cooperative).to be_valid
      end
    end
  end
end
