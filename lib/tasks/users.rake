# frozen_string_literal: true

namespace :users do
  desc "Delete user (dry run)"
  task :delete_user_dry_run, %i[user_id] => :environment do |_, args|
    run_deletion_task("delete_user_dry_run", args, rollback: true)
  end

  desc "Delete user"
  task :delete_user, %i[user_id] => :environment do |_, args|
    # This task doesn't check whether the user is associated with any forms or groups.
    # Before running the task, remove the user from any groups and reassign their forms to another user.
    run_deletion_task("delete_user", args, rollback: false)
  end

  desc "Let a user view the signing secret for webhooks on forms they can access"
  task :grant_webhook_signing_secret_access, %i[email] => :environment do |_, args|
    update_webhook_signing_secret_access("grant_webhook_signing_secret_access", args, can_view: true)
  end

  desc "Stop a user viewing the signing secret for webhooks"
  task :revoke_webhook_signing_secret_access, %i[email] => :environment do |_, args|
    update_webhook_signing_secret_access("revoke_webhook_signing_secret_access", args, can_view: false)
  end
end

def update_webhook_signing_secret_access(task_name, args, can_view:)
  usage_message = "usage: rake users:#{task_name}[<email>]"
  abort usage_message if args[:email].blank?

  user = User.find_by("lower(email) = ?", args[:email].strip.downcase)
  abort "No user found with email #{args[:email]}" if user.nil?

  user.update!(can_view_webhook_signing_secrets: can_view)

  if can_view
    Rails.logger.info("Granted webhook signing secret access to user #{user.id}")
  else
    Rails.logger.info("Revoked webhook signing secret access from user #{user.id}")
  end
end

def update_user_roles
  Rails.logger.info("Number of trial users: #{User.where(role: 'trial').count}")
  Rails.logger.info("Number of editor users: #{User.where(role: 'editor').count}")
  Rails.logger.info("Number of standard users: #{User.where(role: 'standard').count}")
  Rails.logger.info("Number of organisation_admin users: #{User.where(role: 'organisation_admin').count}")
  Rails.logger.info("Number of super_admin users: #{User.where(role: 'super_admin').count}")

  User.where(role: %w[trial editor]).update_all(role: "standard")

  Rails.logger.info("Number of trial users: #{User.where(role: 'trial').count}")
  Rails.logger.info("Number of editor users: #{User.where(role: 'editor').count}")
  Rails.logger.info("Number of standard users: #{User.where(role: 'standard').count}")
  Rails.logger.info("Number of organisation_admin users: #{User.where(role: 'organisation_admin').count}")
  Rails.logger.info("Number of super_admin users: #{User.where(role: 'super_admin').count}")
end

def run_deletion_task(task_name, args, rollback:)
  usage_message = "usage: rake #{task_name}[<user_id>]"
  abort usage_message if args[:user_id].blank?

  ActiveRecord::Base.transaction do
    user = User.find(args[:user_id])
    user.destroy!
    Rails.logger.info("Deleted user: #{args[:user_id]}")
    Rails.logger.info("users:delete_user_dry_run: rollback deletion of user #{args[:user_id]}") if rollback
    raise ActiveRecord::Rollback if rollback
  end
end
