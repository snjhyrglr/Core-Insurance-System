RSpec.describe GroupRemit, type: :model do
  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_presence_of(:effectivity_date) }
    it { should validate_presence_of(:expiry_date) }
  end

  describe 'associations' do
    it { should belong_to(:agreement) }
    it { should have_many(:batches) }
  end
end
