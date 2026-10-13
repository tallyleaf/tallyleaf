source "https://rubygems.org"

ruby file: ".ruby-version"

gem "rails", "~> 8.0.3"
gem "pg", "~> 1.5"
gem "puma", ">= 6.4"
gem "propshaft"
gem "bootsnap", require: false
gem "bcrypt", "~> 3.1"
gem "solid_queue"

# Invoice PDFs
gem "prawn", "~> 2.5"
gem "prawn-table", "~> 0.2"

# Tallyleaf's own subscriptions
gem "stripe", "~> 12.6"

group :development, :test do
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "rubocop-rails-omakase", require: false
end
