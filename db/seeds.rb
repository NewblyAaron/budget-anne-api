# Clear existing data to make seed idempotent (or delete existing in order)
puts "Cleaning database..."
Transaction.delete_all
Account.delete_all
Category.delete_all
Membership.delete_all
Group.delete_all
User.delete_all

puts "Creating users..."
alice = User.create!(
  display_name: "Alice Smith",
  email: "alice@example.com",
  password: "password123"
)

bob = User.create!(
  display_name: "Bob Jones",
  email: "bob@example.com",
  password: "password123"
)

charlie = User.create!(
  display_name: "Charlie Brown",
  email: "charlie@example.com",
  password: "password123"
)

puts "Creating groups..."
family_group = Group.create!(
  name: "Family Budget",
  currency: "PHP",
  settings: { tracking_mode: "strict" }
)

house_group = Group.create!(
  name: "Shared House",
  currency: "PHP",
  settings: { tracking_mode: "flexible" }
)

puts "Creating memberships..."
# Family group: Alice (owner), Bob (member)
Membership.create!(user: alice, group: family_group, role: "owner")
Membership.create!(user: bob, group: family_group, role: "member")

# Shared House group: Bob (owner), Charlie (member)
Membership.create!(user: bob, group: house_group, role: "owner")
Membership.create!(user: charlie, group: house_group, role: "member")

puts "Creating categories..."
# Categories for Family Group
groceries = Category.create!(group: family_group, name: "Groceries")
rent = Category.create!(group: family_group, name: "Rent")
utilities = Category.create!(group: family_group, name: "Utilities")
salary = Category.create!(group: family_group, name: "Salary")

# Categories for Shared House
house_rent = Category.create!(group: house_group, name: "Rent")
house_groceries = Category.create!(group: house_group, name: "Groceries")
house_internet = Category.create!(group: house_group, name: "Internet")

puts "Creating accounts..."
# Family accounts
bank_acc = Account.create!(group: family_group, name: "Main Savings", account_type: "bank_account", balance: 5000.00)
cash_acc = Account.create!(group: family_group, name: "Cash Wallet", account_type: "wallet", balance: 250.00)
credit_acc = Account.create!(group: family_group, name: "Credit Card", account_type: "credit_card", balance: -500.00)

# Shared House accounts
house_bank = Account.create!(group: house_group, name: "House Joint Account", account_type: "bank_account", balance: 1200.00)

puts "Creating transactions..."
# Family transactions
# Income
Transaction.create!(
  group: family_group,
  user: alice,
  account: bank_acc,
  category: salary,
  amount: 3000.00,
  transaction_type: "income",
  date: Date.current - 5.days,
  note: "Monthly Paycheck"
)

# Expenses
Transaction.create!(
  group: family_group,
  user: alice,
  account: bank_acc,
  category: rent,
  amount: 1200.00,
  transaction_type: "expense",
  date: Date.current - 4.days,
  note: "June Rent"
)

Transaction.create!(
  group: family_group,
  user: bob,
  account: cash_acc,
  category: groceries,
  amount: 45.50,
  transaction_type: "expense",
  date: Date.current - 2.days,
  note: "Weekly market run"
)

# Transfer: Transfer 100 from Bank Account to Cash
Transaction.create!(
  group: family_group,
  user: alice,
  account: bank_acc,
  to_account: cash_acc,
  amount: 100.00,
  transaction_type: "transfer",
  date: Date.current - 1.day,
  note: "ATM withdrawal"
)

# Shared House transactions
Transaction.create!(
  group: house_group,
  user: bob,
  account: house_bank,
  category: house_rent,
  amount: 800.00,
  transaction_type: "expense",
  date: Date.current - 3.days,
  note: "Apartment Rent"
)

Transaction.create!(
  group: house_group,
  user: charlie,
  account: house_bank,
  category: house_internet,
  amount: 50.00,
  transaction_type: "expense",
  date: Date.current - 1.day,
  note: "Fiber Internet bill"
)

puts "Seed data loaded successfully!"
