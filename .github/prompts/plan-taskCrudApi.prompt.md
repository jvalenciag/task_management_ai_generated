# Plan: Task CRUD API with API Key Auth

Build RESTful API endpoints for Task management with User association, API key authentication, and RSpec integration tests. Uses Rails 8.1.1 API-only mode with SQLite3.

## Steps

1. **Add required gems** to Gemfile: add `rspec-rails` (testing), uncomment `bcrypt` (for `has_secure_token`), and run `bundle install` followed by `rails generate rspec:install`.

2. **Create User model** with migration: attributes `name:string`, `email:string`, `api_key:string` (indexed, unique). Add `has_secure_token :api_key` and `has_many :tasks` association.

3. **Create Task model** with migration: attributes `title:string`, `description:text`, `status:integer` (enum), `due_date:datetime`, `user:references`. Define enum `status: { pending: 0, in_progress: 1, completed: 2, cancelled: 3 }` and add validations for `title` (presence), `due_date` (future date via custom validator), and `status` (presence).

4. **Implement API key authentication** in `app/controllers/application_controller.rb`: add `before_action :authenticate_with_api_key` that reads `Authorization` header, finds user by token, and returns 401 if invalid.

5. **Configure Pagy** for API pagination: create `config/initializers/pagy.rb` with default items per page (e.g., 20). Include `Pagy::Backend` in `ApplicationController`.

6. **Create TasksController** at `app/controllers/tasks_controller.rb` with standard CRUD actions (`index`, `show`, `create`, `update`, `destroy`), scoped to `current_user.tasks`, returning JSON responses with appropriate HTTP status codes.

7. **Define routes** in `config/routes.rb`: add `resources :tasks` for all RESTful routes. 

8. **Write RSpec request specs** at `spec/requests/tasks_spec.rb`: cover all CRUD operations, authentication (valid/invalid API key), validation errors, and edge cases (not found, unauthorized access to other user's tasks).

## Configuration

- **API key transmission**: Use `Authorization: Bearer <api_key>` header format
- **Error response format**: Simple `{ "error": "message" }` structure
- **Task ownership**: Return `404 Not Found` when accessing another user's task (hides existence)
- **Pagination**: Use `page` query param, return metadata with `{ tasks: [...], pagination: { page: 1, items: 20, count: 50, pages: 3 } }`
