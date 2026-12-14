# Add your own tasks in files placed in lib/tasks ending in .rake,
# for example lib/tasks/capistrano.rake, and they will automatically be available to Rake.

require_relative "config/application"

Rails.application.load_tasks

# Some Rails tasks (including db:fixtures:load) use the primary connection directly.
Rake::Task["db:load_config"].clear.enhance do
  abort "Rashboard is read-only. Manage the PostgreSQL database outside Rails."
end
