# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class ChildAttachmentsTest < Redmine::IntegrationTest
  fixtures :projects, :users, :email_addresses, :roles, :members, :member_roles,
           :trackers, :projects_trackers, :enabled_modules, :issue_statuses,
           :issues, :enumerations, :workflows, :user_preferences,
           :custom_fields, :custom_values, :custom_fields_projects, :custom_fields_trackers

  def setup
    log_user('jsmith', 'jsmith')
    @parent = Issue.generate!(project_id: 1, subject: 'Parent')
  end

  def test_thumbnails_of_child_issues_are_lazy_loaded
    add_child_with_images(2)

    get "/issues/#{@parent.id}"

    assert_response :success
    assert_select '#child-attachments-section .attachment', 2
    assert_select '#child-attachments-section .thumbnail img[src^="/attachments/thumbnail/"]', 2
    assert_select '#child-attachments-section .thumbnail img:not([loading=lazy])', 0
  end

  def test_every_child_attachment_stays_listed_with_its_links
    child = add_child_with_images(1)
    attachment = child.attachments.first

    get "/issues/#{@parent.id}"

    assert_response :success
    assert_select '#child-attachments-section' do
      assert_select 'a.filename[href=?]', "/attachments/#{attachment.id}", text: attachment.filename
      assert_select '.author', text: /#{Regexp.escape(attachment.author.name)}/
      assert_select '.see-in-issue a[href=?]', "/issues/#{child.id}"
      assert_select 'a.insert-attachment-link[data-attachment-id=?]', attachment.id.to_s
    end
    json = JSON.parse(css_select('#child-attachments-json-data').first.text)
    assert_equal [attachment.id], json.map { |a| a['id'] }
  end

  def test_query_count_does_not_grow_with_the_number_of_attachments
    child = add_child_with_images(2)
    get "/issues/#{@parent.id}" # warm up settings and other caches
    few = count_queries { get "/issues/#{@parent.id}" }

    add_images(child, 10)
    many = count_queries { get "/issues/#{@parent.id}" }

    assert_response :success
    assert_select '#child-attachments-section .attachment', 12
    assert_equal few, many
  end

  def test_no_section_without_child_attachments
    Issue.generate!(project_id: 1, parent_issue_id: @parent.id)

    get "/issues/#{@parent.id}"

    assert_response :success
    assert_select '#child-attachments-section', 0
  end

  private

  def add_child_with_images(count)
    child = Issue.generate!(project_id: 1, parent_issue_id: @parent.id, subject: 'Child')
    add_images(child, count)
    child
  end

  def add_images(issue, count)
    count.times do |n|
      Attachment.create!(
        container: issue, author_id: 2, filename: "image-#{n}.png", disk_filename: "image-#{n}.png",
        disk_directory: '2026/12', filesize: 10, content_type: 'image/png', digest: "d#{n}"
      )
    end
  end

  # Includes queries answered by the query cache: they still cost CPU per row.
  def count_queries(&block)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == 'SCHEMA' }
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &block)
    count
  end
end
