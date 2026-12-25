require 'date'

class App
  attr_reader :books, :people, :rentals

  def initialize
    @books = []
    @people = []
    @rentals = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
      return
    end

    @books.each do |book|
      puts "Title: #{book.title}, Author: #{book.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |person|
      puts "[#{person.class}] ID: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets&.strip

    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection. Please enter 1 or 2.'
    end
  end

  def create_student
    print 'Name: '
    name = gets&.strip

    unless valid_name?(name)
      puts 'Invalid name. Name cannot be empty.'
      return
    end

    print 'Age: '
    age = parse_non_negative_integer(gets)

    if age.nil?
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end

    print 'Parent permission? (Y/N): '
    permission = gets&.strip&.upcase

    unless %w[Y N].include?(permission)
      puts 'Invalid parent permission. Please enter Y or N.'
      return
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    puts 'Student created successfully.'
    student
  end

  def create_teacher
    print 'Name: '
    name = gets&.strip

    unless valid_name?(name)
      puts 'Invalid name. Name cannot be empty.'
      return
    end

    print 'Age: '
    age = parse_non_negative_integer(gets)

    if age.nil?
      puts 'Invalid age. Please enter a non-negative integer.'
      return
    end

    print 'Specialization: '
    specialization = gets&.strip

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Teacher created successfully.'
    teacher
  end

  def create_book
    print 'Title: '
    title = gets&.strip

    print 'Author: '
    author = gets&.strip

    if title.nil? || title.empty? || author.nil? || author.empty?
      puts 'Title and author cannot be empty.'
      return
    end

    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully.'
    book
  end

  def create_rental(date = Date.today)
    if @books.empty? || @people.empty?
      puts 'At least one book and one person are required to create a rental.'
      return
    end

    puts 'Select a book'
    @books.each_with_index do |book, index|
      puts "#{index}: #{book.title} by #{book.author}"
    end

    book_index = parse_non_negative_integer(gets)

    unless book_index && book_index < @books.length
      puts 'Invalid book index.'
      return
    end

    puts 'Select a person'
    @people.each_with_index do |person, index|
      puts "#{index}: [#{person.class}] #{person.name}, ID: #{person.id}"
    end

    person_index = parse_non_negative_integer(gets)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid person index.'
      return
    end

    rental = Rental.new(date, @books[book_index], @people[person_index])
    @rentals << rental
    puts 'Rental created successfully.'
    rental
  end

  def list_rentals
    print 'ID of person: '
    person_id = parse_non_negative_integer(gets)

    if person_id.nil?
      puts 'Invalid person ID.'
      return
    end

    person = @people.find { |pr| pr.id == person_id }

    unless person
      puts 'Person not found.'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found.'
      return
    end

    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title} by #{rental.book.author}"
    end
  end

  private

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) &&
      book_index.is_a?(Integer) &&
      person_index >= 0 &&
      person_index < @people.length &&
      book_index >= 0 &&
      book_index < @books.length
  end

  def valid_name?(name)
    name.is_a?(String) && !name.strip.empty?
  end

  def parse_non_negative_integer(value)
    text = value.to_s.strip
    return nil unless text.match?(/\A[0-9]+\z/)

    text.to_i
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, 'Subclasses must implement correct_name'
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
    super[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person

    @book.rentals << self
    @person.rentals << self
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

  def add_student(student)
    @students << student unless @students.include?(student)
    student.classroom = self unless student.classroom.equal?(self)
    student
  end

  def remove_student(student)
    @students.delete(student)
    student.classroom = nil if student.classroom.equal?(self)
    student
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :rentals, :parent_permission

  @next_id = 0

  def self.next_id
    @next_id += 1
  end

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    @id = Person.next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def name=(value)
    normalized_name = value.to_s.strip
    @name = normalized_name.empty? ? 'Unknown' : normalized_name
  end

  def age=(value)
    text = value.to_s.strip
    @age = text.match?(/\A[0-9]+\z/) ? text.to_i : 0
  end

  def parent_permission=(value)
    @parent_permission = case value
                         when true
                           true
                         when String
                           %w[y yes true].include?(value.strip.downcase)
                         else
                           false
                         end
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

  def of_age?
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && !@classroom.equal?(room)

    @classroom = room

    if @classroom && !@classroom.students.include?(self)
      @classroom.students << self
    end

    @classroom
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(age, name)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end