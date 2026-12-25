require 'date'

class App
  MAX_INPUT_ATTEMPTS = 3

  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |book|
      puts "title: #{book.title}, author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    attempts = 0

    loop do
      choice = read_input('Student(1) or Teacher(2)? ')
      return if choice.nil?

      case choice.strip
      when '1'
        return create_student
      when '2'
        return create_teacher
      else
        puts 'Invalid selection. Please enter 1 for student or 2 for teacher.'
        attempts += 1
        return if attempts >= MAX_INPUT_ATTEMPTS
      end
    end
  end

  def create_student
    name = prompt_for_name('Name: ')
    return if name.nil?

    age = prompt_for_age('Age: ')
    return if age.nil?

    parent_permission = prompt_for_permission('Parent permission? (Y/N): ')
    return if parent_permission.nil?

    student = Student.new(
      age,
      nil,
      name,
      parent_permission: parent_permission
    )
    @people << student
    student
  end

  def create_teacher
    name = prompt_for_name('Name: ')
    return if name.nil?

    age = prompt_for_age('Age: ')
    return if age.nil?

    specialization = prompt_for_name('Specialization: ')
    return if specialization.nil?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    teacher
  end

  def create_book
    title = prompt_for_name('Title: ')
    return if title.nil?

    author = prompt_for_name('Author: ')
    return if author.nil?

    book = Book.new(title, author)
    @books << book
    book
  end

  def create_rental
    if @books.empty?
      puts 'No books available'
      return
    end

    if @people.empty?
      puts 'No one has registered'
      return
    end

    puts 'Select a book'
    @books.each_with_index do |book, index|
      puts "#{index}: #{book.title}"
    end

    book_index = prompt_for_index('Book index: ', @books)
    return if book_index.nil?

    puts 'Select person'
    @people.each_with_index do |person, index|
      puts "#{index}: #{person.name}"
    end

    person_index = prompt_for_index('Person index: ', @people)
    return if person_index.nil?

    return unless valid_indices?(person_index, book_index)

    Rental.new(Date.today, @books[book_index], @people[person_index])
  end

  def list_rentals
    input = read_input('ID of person: ')
    return if input.nil?

    person_id = parse_integer(input)
    person = @people.find { |registered_person| registered_person.id == person_id }

    if person.nil?
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found'
      return
    end

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title}"
    end
  end

  private

  def read_input(prompt)
    print prompt
    input = gets
    return nil if input.nil?

    input.to_s.chomp
  end

  def prompt_for_name(prompt)
    attempts = 0

    loop do
      value = read_input(prompt)
      return nil if value.nil?

      value = value.strip
      return value unless value.empty?

      puts 'Value cannot be empty.'
      attempts += 1
      return nil if attempts >= MAX_INPUT_ATTEMPTS
    end
  end

  def prompt_for_age(prompt)
    attempts = 0

    loop do
      value = read_input(prompt)
      return nil if value.nil?

      age = parse_non_negative_integer(value)
      return age unless age.nil?

      puts 'Invalid age. Please enter a non-negative integer.'
      attempts += 1
      return nil if attempts >= MAX_INPUT_ATTEMPTS
    end
  end

  def prompt_for_permission(prompt)
    attempts = 0

    loop do
      value = read_input(prompt)
      return nil if value.nil?

      case value.strip.upcase
      when 'Y'
        return true
      when 'N'
        return false
      else
        puts 'Invalid response. Please enter Y or N.'
        attempts += 1
        return nil if attempts >= MAX_INPUT_ATTEMPTS
      end
    end
  end

  def prompt_for_index(prompt, collection)
    attempts = 0

    loop do
      value = read_input(prompt)
      return nil if value.nil?

      index = parse_integer(value)
      return index if valid_index?(index, collection)

      puts 'Invalid index.'
      attempts += 1
      return nil if attempts >= MAX_INPUT_ATTEMPTS
    end
  end

  def parse_non_negative_integer(value)
    text = value.to_s.strip
    return nil unless text.match?(/\A\d+\z/)

    text.to_i
  end

  def parse_integer(value)
    Integer(value.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def valid_index?(index, collection)
    index.is_a?(Integer) && index >= 0 && index < collection.length
  end

  def valid_indices?(person_index, book_index)
    valid_index?(person_index, @people) && valid_index?(book_index, @books)
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement #correct_name"
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    super.to_s[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person

    book.rentals << self if book.respond_to?(:rentals) && book.rentals.is_a?(Array)
    person.rentals << self if person.respond_to?(:rentals) && person.rentals.is_a?(Array)
  end
end

class Book
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title = title
    @author = author
    @rentals = []
  end

  def rentals=(value)
    @rentals = value.is_a?(Array) ? value : []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def students=(value)
    @students = value.is_a?(Array) ? value : []
  end

  def add_student(student)
    return if student.nil?

    students << student unless students.include?(student)
    student.classroom = self if student.respond_to?(:classroom=)
    student
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :rentals, :parent_permission

  def initialize(age = nil, name = nil, parent_permission: true)
    resolved_age, resolved_name = resolve_arguments(age, name)

    @id = generate_id
    self.name = resolved_name
    self.age = resolved_age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def id=(value)
    parsed_id = parse_integer(value)
    @id = parsed_id.nil? ? (@id || generate_id) : parsed_id
  end

  def name=(value)
    @name = normalize_name(value)
  end

  def age=(value)
    @age = normalize_age(value)
  end

  def parent_permission=(value)
    @parent_permission = normalize_permission(value)
  end

  def rentals=(value)
    @rentals = value.is_a?(Array) ? value : []
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    Rental.new(date, book, self)
  end

  private

  def resolve_arguments(first, second)
    if first.is_a?(String) && !integer_like?(first) &&
       (second.nil? || integer_like?(second) || second.is_a?(Numeric))
      [second, first]
    else
      [first, second]
    end
  end

  def integer_like?(value)
    value.is_a?(Integer) ||
      (value.is_a?(String) && value.strip.match?(/\A[+-]?\d+\z/))
  end

  def parse_integer(value)
    return value if value.is_a?(Integer)

    Integer(value.to_s.strip, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def generate_id
    rand(1..1000)
  end

  def normalize_name(value)
    name = value.to_s.strip
    name.empty? ? 'Unknown' : name
  end

  def normalize_age(value)
    age = parse_integer(value)
    age.nil? || age.negative? ? 0 : age
  end

  def normalize_permission(value)
    case value
    when true, false
      value
    when Integer
      value != 0
    when String
      case value.strip.downcase
      when 'y', 'yes', 'true', '1'
        true
      else
        false
      end
    else
      false
    end
  end

  def of_age?
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name, parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom unless classroom.nil?
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(classroom)
    previous_classroom = @classroom

    unless previous_classroom.equal?(classroom)
      if previous_classroom.respond_to?(:students) &&
         previous_classroom.students.is_a?(Array)
        previous_classroom.students.delete(self)
      end

      @classroom = classroom
    end

    if classroom.respond_to?(:students) && classroom.students.is_a?(Array)
      classroom.students << self unless classroom.students.include?(self)
    end

    classroom
  end
end

class Teacher < Person
  attr_reader :specialization

  def initialize(age, specialization, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    self.specialization = specialization
  end

  def specialization=(value)
    specialization = value.to_s.strip
    @specialization = specialization.empty? ? 'Unknown' : specialization
  end

  def can_use_services?
    true
  end
end