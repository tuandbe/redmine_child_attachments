# frozen_string_literal: true

Redmine::Plugin.register :redmine_child_attachments do
  name 'Redmine Child Attachments'
  author 'tuandbe'
  description 'This plugin displays attachments from child issues in the parent issue and allows embedding them.'
  version '1.0.2'
  url 'https://github.com/tuandbe/redmine_child_attachments'
  author_url 'https://github.com/tuannde'
  requires_redmine version_or_higher: '5.0.0'

  # Load hooks and patches using absolute paths to ensure reliability during initialization.
  begin
    # Load hook for adding custom CSS to the page head
    require_dependency File.join(File.dirname(__FILE__), 'lib', 'redmine_child_attachments', 'hooks.rb')

    # Load the hook listener for displaying child attachments in a separate block.
    require_dependency File.join(File.dirname(__FILE__), 'lib', 'redmine_child_attachments', 'hooks_listener.rb')

    # Apply the Issue patch which adds the `all_attachments` method.
    issue_patch = File.join(File.dirname(__FILE__), 'lib', 'redmine_child_attachments', 'patches', 'issue_patch.rb')
    require_dependency issue_patch
    unless Issue.included_modules.include?(RedmineChildAttachments::Patches::IssuePatch)
      Issue.send(:include, RedmineChildAttachments::Patches::IssuePatch)
    end
  rescue LoadError => e
    # This construction allows the plugin to function gracefully even if other plugins are missing.
    Rails.logger.error "Error loading RedmineChildAttachments plugin hooks or patches: #{e.message}"
  end
end
