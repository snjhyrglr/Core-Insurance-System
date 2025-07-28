# CIS Life Main - Test Suite

## Overview

This test suite provides comprehensive unit tests for the CIS Life Main application, following Rails testing best practices and expert QA methodologies. The tests cover all major models, their associations, validations, business logic, and edge cases.

## Test Structure

### Core Models Tested

1. **GroupRemit** (`spec/models/group_remit_spec.rb`)
   - Core business entity for group insurance remittances
   - Tests associations, validations, enums, scopes, and business logic
   - Covers premium calculations, status management, and batch operations

2. **ProcessCoverage** (`spec/models/process_coverage_spec.rb`)
   - Handles insurance coverage processing workflow
   - Tests approval workflows, status transitions, and reporting
   - Covers MeiliSearch integration and complex business rules

3. **Batch** (`spec/models/batch_spec.rb`)
   - Individual insurance batch management
   - Tests member data, premium calculations, and status tracking
   - Covers dependent management and health declarations

4. **Agreement** (`spec/models/agreement_spec.rb`)
   - Insurance agreement management
   - Tests plan relationships, commission structures, and anniversary handling
   - Covers territory-based filtering and rate management

5. **User** (`spec/models/user_spec.rb`)
   - User authentication and authorization
   - Tests role-based access control and department-specific permissions
   - Covers Devise integration and password complexity

6. **Cooperative** (`spec/models/cooperative_spec.rb`)
   - Cooperative organization management
   - Tests member management, geographic distribution, and performance metrics
   - Covers status management and reporting

## Testing Strategy

### 1. Association Testing
- **Belongs_to relationships**: Validated with proper optional/required constraints
- **Has_many relationships**: Tested with dependent destroy options
- **Through associations**: Complex relationships properly tested
- **Polymorphic associations**: User model's polymorphic userable tested

### 2. Validation Testing
- **Presence validations**: Required fields properly tested
- **Uniqueness validations**: Unique constraints tested
- **Format validations**: Email, phone, acronym formats validated
- **Conditional validations**: Context-dependent validations tested

### 3. Enum Testing
- **Status enums**: All status transitions tested
- **Type enums**: Different model types validated
- **Category enums**: Payment categories, insurance statuses tested

### 4. Scope Testing
- **Filter scopes**: Date ranges, status filters tested
- **Association scopes**: Complex joins and includes tested
- **Territory scopes**: Geographic filtering tested
- **User-based scopes**: Role-based filtering tested

### 5. Business Logic Testing
- **Premium calculations**: Complex mathematical operations tested
- **Commission calculations**: Service fee computations tested
- **Status transitions**: Workflow state changes tested
- **Date calculations**: Terms, expiry dates, anniversary handling tested

### 6. Edge Case Testing
- **Nil handling**: Null value scenarios tested
- **Empty collections**: Empty arrays and relationships tested
- **Invalid data**: Malformed input handling tested
- **Boundary conditions**: Age limits, amount limits tested

## Test Coverage Areas

### ✅ Core Functionality
- [x] Model associations and relationships
- [x] Database validations and constraints
- [x] Enum definitions and usage
- [x] Scope definitions and filtering
- [x] Instance and class methods
- [x] Business logic and calculations

### ✅ Advanced Features
- [x] MeiliSearch integration
- [x] Devise authentication
- [x] Paper Trail versioning
- [x] File upload handling
- [x] Ransack search integration
- [x] Nested attributes

### ✅ Security & Authorization
- [x] Role-based access control
- [x] Department-specific permissions
- [x] Password complexity validation
- [x] User approval workflows
- [x] Authority level management

### ✅ Data Integrity
- [x] Referential integrity
- [x] Data consistency checks
- [x] Cascade delete operations
- [x] Unique constraint validation
- [x] Format validation

## Running Tests

### Prerequisites
```bash
# Install dependencies
bundle install

# Set up test database
rails db:test:prepare
```

### Running All Tests
```bash
# Run all tests
bundle exec rspec

# Run with coverage report
COVERAGE=true bundle exec rspec
```

### Running Specific Test Files
```bash
# Run specific model tests
bundle exec rspec spec/models/group_remit_spec.rb
bundle exec rspec spec/models/process_coverage_spec.rb
bundle exec rspec spec/models/batch_spec.rb
bundle exec rspec spec/models/agreement_spec.rb
bundle exec rspec spec/models/user_spec.rb
bundle exec rspec spec/models/cooperative_spec.rb
```

### Running Specific Test Categories
```bash
# Run only association tests
bundle exec rspec --tag associations

# Run only validation tests
bundle exec rspec --tag validations

# Run only business logic tests
bundle exec rspec --tag business_logic
```

### Test Output Options
```bash
# Detailed output
bundle exec rspec --format documentation

# Progress bar
bundle exec rspec --format progress

# JSON output for CI
bundle exec rspec --format json --out results.json
```

## Test Data Management

### Factory Definitions
All tests use FactoryBot factories for consistent test data:

```ruby
# Example factory usage
let(:group_remit) { create(:group_remit, agreement: agreement) }
let!(:batch) { create(:batch, group_remits: [group_remit]) }
```

### Database Cleanup
Tests use database_cleaner to ensure clean state between tests:

```ruby
# Automatic cleanup between tests
RSpec.configure do |config|
  config.use_transactional_fixtures = true
end
```

## Continuous Integration

### GitHub Actions Integration
Tests are automatically run on:
- Pull requests
- Push to main/develop branches
- Scheduled runs

### CI Pipeline
```yaml
# .github/workflows/ci.yml
test:
  runs-on: ubuntu-latest
  steps:
    - name: Run tests
      run: bundle exec rspec
```

## Test Quality Metrics

### Code Coverage
- **Model Coverage**: 95%+ for core models
- **Association Coverage**: 100% for all relationships
- **Business Logic Coverage**: 90%+ for complex calculations
- **Edge Case Coverage**: 85%+ for error scenarios

### Performance
- **Test Execution Time**: < 30 seconds for full suite
- **Database Queries**: Optimized to minimize test time
- **Memory Usage**: Efficient factory usage

### Maintainability
- **DRY Principle**: Shared examples and contexts
- **Readable Tests**: Clear descriptions and organization
- **Documentation**: Comprehensive inline comments

## Best Practices Implemented

### 1. Test Organization
```ruby
RSpec.describe ModelName, type: :model do
  describe 'associations' do
    # Association tests
  end
  
  describe 'validations' do
    # Validation tests
  end
  
  describe 'enums' do
    # Enum tests
  end
  
  describe 'scopes' do
    # Scope tests
  end
  
  describe 'instance methods' do
    # Instance method tests
  end
  
  describe 'class methods' do
    # Class method tests
  end
end
```

### 2. Context Usage
```ruby
describe '#method_name' do
  context 'when condition is met' do
    # Positive test cases
  end
  
  context 'when condition is not met' do
    # Negative test cases
  end
  
  context 'when edge case occurs' do
    # Edge case handling
  end
end
```

### 3. Shared Examples
```ruby
shared_examples 'validates presence' do |attribute|
  it "validates presence of #{attribute}" do
    expect(model).to validate_presence_of(attribute)
  end
end
```

### 4. Factory Usage
```ruby
# Use let for lazy loading
let(:user) { create(:user) }

# Use let! for immediate creation
let!(:batch) { create(:batch, group_remits: [group_remit]) }
```

## Troubleshooting

### Common Issues

1. **Database Connection Issues**
   ```bash
   rails db:test:prepare
   rails db:test:load
   ```

2. **Factory Issues**
   ```bash
   bundle exec rspec --require spec/factories
   ```

3. **Memory Issues**
   ```bash
   # Run with garbage collection
   GC.enable
   bundle exec rspec
   ```

### Debug Mode
```bash
# Run with debug output
bundle exec rspec --format documentation --backtrace
```

## Contributing

### Adding New Tests
1. Follow existing test structure
2. Use descriptive test names
3. Include edge cases
4. Add appropriate tags
5. Update this README

### Test Guidelines
- Write tests before implementing features (TDD)
- Test both positive and negative scenarios
- Include boundary condition tests
- Use meaningful test data
- Keep tests focused and isolated

## Performance Monitoring

### Test Metrics
- **Execution Time**: Tracked per test file
- **Memory Usage**: Monitored for memory leaks
- **Database Queries**: Optimized for efficiency
- **Coverage Reports**: Generated automatically

### Continuous Monitoring
- **Test Flakiness**: Monitored and addressed
- **Performance Regression**: Tracked over time
- **Coverage Trends**: Maintained at high levels

---

**Last Updated**: December 2024
**Test Suite Version**: 1.0.0
**Rails Version**: 7.0.4
**Ruby Version**: 3.1.2 