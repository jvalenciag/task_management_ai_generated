require "rails_helper"

RSpec.describe "Tasks API", type: :request do
  let(:user) { User.create!(name: "Test User", email: "test@example.com") }
  let(:other_user) { User.create!(name: "Other User", email: "other@example.com") }
  let(:auth_headers) { { "Authorization" => "Bearer #{user.api_key}" } }
  let(:invalid_headers) { { "Authorization" => "Bearer invalid_token" } }

  let(:valid_attributes) do
    {
      title: "Complete project",
      description: "Finish the task management API",
      status: "pending",
      due_date: 1.week.from_now
    }
  end

  let(:invalid_attributes) do
    {
      title: "",
      description: "Missing title",
      status: "pending",
      due_date: 1.week.from_now
    }
  end

  describe "Authentication" do
    context "without authentication" do
      it "returns unauthorized status" do
        get "/tasks"
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with invalid API key" do
      it "returns unauthorized status" do
        get "/tasks", headers: invalid_headers
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context "with valid API key" do
      it "allows access to the resource" do
        get "/tasks", headers: auth_headers
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "GET /tasks" do
    before do
      user.tasks.create!(valid_attributes)
      user.tasks.create!(valid_attributes.merge(title: "Another task"))
    end

    it "returns all tasks for the authenticated user" do
      get "/tasks", headers: auth_headers

      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["tasks"].size).to eq(2)
    end

    it "includes pagination metadata" do
      get "/tasks", headers: auth_headers

      json = JSON.parse(response.body)
      expect(json["pagination"]).to include("page", "items", "count", "pages")
      expect(json["pagination"]["count"]).to eq(2)
    end

    it "does not return tasks from other users" do
      other_user.tasks.create!(valid_attributes.merge(title: "Other user task"))

      get "/tasks", headers: auth_headers

      json = JSON.parse(response.body)
      expect(json["tasks"].size).to eq(2)
      expect(json["tasks"].map { |t| t["title"] }).not_to include("Other user task")
    end

    it "paginates results" do
      18.times { |i| user.tasks.create!(valid_attributes.merge(title: "Task #{i}")) }

      get "/tasks", params: { page: 1 }, headers: auth_headers
      json = JSON.parse(response.body)
      expect(json["tasks"].size).to eq(20)
      expect(json["pagination"]["pages"]).to eq(1)
    end
  end

  describe "GET /tasks/:id" do
    let!(:task) { user.tasks.create!(valid_attributes) }

    context "when the task exists and belongs to the user" do
      it "returns the task" do
        get "/tasks/#{task.id}", headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["title"]).to eq("Complete project")
      end
    end

    context "when the task does not exist" do
      it "returns not found status" do
        get "/tasks/99999", headers: auth_headers

        expect(response).to have_http_status(:not_found)
        expect(JSON.parse(response.body)["error"]).to eq("Task not found")
      end
    end

    context "when the task belongs to another user" do
      let!(:other_task) { other_user.tasks.create!(valid_attributes.merge(title: "Secret task")) }

      it "returns not found status (hides existence)" do
        get "/tasks/#{other_task.id}", headers: auth_headers

        expect(response).to have_http_status(:not_found)
        expect(JSON.parse(response.body)["error"]).to eq("Task not found")
      end
    end
  end

  describe "POST /tasks" do
    context "with valid parameters" do
      it "creates a new task" do
        expect {
          post "/tasks", params: { task: valid_attributes }, headers: auth_headers
        }.to change(Task, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it "returns the created task" do
        post "/tasks", params: { task: valid_attributes }, headers: auth_headers

        expect(JSON.parse(response.body)["title"]).to eq("Complete project")
        expect(JSON.parse(response.body)["status"]).to eq("pending")
      end

      it "associates the task with the authenticated user" do
        post "/tasks", params: { task: valid_attributes }, headers: auth_headers

        expect(Task.last.user).to eq(user)
      end
    end

    context "with invalid parameters" do
      it "does not create a new task" do
        expect {
          post "/tasks", params: { task: invalid_attributes }, headers: auth_headers
        }.not_to change(Task, :count)

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it "returns validation errors for missing title" do
        post "/tasks", params: { task: invalid_attributes }, headers: auth_headers

        expect(JSON.parse(response.body)["errors"]["title"]).to include("can't be blank")
      end

      it "returns validation errors for past due date" do
        post "/tasks", params: { task: valid_attributes.merge(due_date: 1.day.ago) }, headers: auth_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]["due_date"]).to include("must be in the future")
      end

      it "returns validation errors for missing status" do
        post "/tasks", params: { task: valid_attributes.merge(status: nil) }, headers: auth_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]["status"]).to include("can't be blank")
      end
    end

    context "with all status values" do
      %w[pending in_progress completed cancelled].each do |status|
        it "accepts status '#{status}'" do
          post "/tasks", params: { task: valid_attributes.merge(status: status) }, headers: auth_headers

          expect(response).to have_http_status(:created)
          expect(JSON.parse(response.body)["status"]).to eq(status)
        end
      end
    end
  end

  describe "PATCH /tasks/:id" do
    let!(:task) { user.tasks.create!(valid_attributes) }

    context "with valid parameters" do
      it "updates the task" do
        patch "/tasks/#{task.id}", params: { task: { title: "Updated title" } }, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["title"]).to eq("Updated title")
      end

      it "updates the status" do
        patch "/tasks/#{task.id}", params: { task: { status: "completed" } }, headers: auth_headers

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)["status"]).to eq("completed")
      end
    end

    context "with invalid parameters" do
      it "returns validation errors" do
        patch "/tasks/#{task.id}", params: { task: { title: "" } }, headers: auth_headers

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["errors"]["title"]).to include("can't be blank")
      end
    end

    context "when the task does not exist" do
      it "returns not found status" do
        patch "/tasks/99999", params: { task: { title: "Updated" } }, headers: auth_headers

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when the task belongs to another user" do
      let!(:other_task) { other_user.tasks.create!(valid_attributes) }

      it "returns not found status (hides existence)" do
        patch "/tasks/#{other_task.id}", params: { task: { title: "Hacked!" } }, headers: auth_headers

        expect(response).to have_http_status(:not_found)
        expect(other_task.reload.title).to eq("Complete project")
      end
    end
  end

  describe "DELETE /tasks/:id" do
    let!(:task) { user.tasks.create!(valid_attributes) }

    context "when the task exists and belongs to the user" do
      it "deletes the task" do
        expect {
          delete "/tasks/#{task.id}", headers: auth_headers
        }.to change(Task, :count).by(-1)

        expect(response).to have_http_status(:no_content)
      end
    end

    context "when the task does not exist" do
      it "returns not found status" do
        delete "/tasks/99999", headers: auth_headers

        expect(response).to have_http_status(:not_found)
      end
    end

    context "when the task belongs to another user" do
      let!(:other_task) { other_user.tasks.create!(valid_attributes) }

      it "returns not found status and does not delete" do
        expect {
          delete "/tasks/#{other_task.id}", headers: auth_headers
        }.not_to change(Task, :count)

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
