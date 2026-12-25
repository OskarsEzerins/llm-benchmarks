require 'date'

class App
  attr_reader :books, :people

  def initialize
    @books  = []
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
    print 'Student(1) or Teacher(2)? '
    case read_input
    when '1' then create_student
    when '2' then create_teacher
    else
      puts 'Invalid option'
      nil
    end
  end

  def create_student
    print 'Name: '
    name = read_input
    print 'Age: '
    age = read_age
    return if age.nil?

    print 'Parent permission? [Y/N]: '
    permission = read_permission
    student = Student.new(age, nil, name, parent_permission: permission)
    @people << student
    puts 'Student created successfully'
    student
  end

  def create_teacher
    print 'Name: '
    name = read_input
    print 'Age: '
    age = read_age
    return if age.nil?

    print 'Specialization: '
    specialization = read_input
    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Teacher created successfully'
    teacher
  end

  def create_book
    print 'Title: '
    title = read_input
    print 'Author: '
    author = read_input
    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully'
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'At least one book and one person are required to create a rental'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |book, i| puts "#{i}: #{book.title}" }
    book_index = read_integer

    puts 'Select person'
    @people.each_with_index { |person, i| puts "#{i}: #{person.name}" }
    person_index = read_integer

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection'
      return
    end

    rental = Rental.new(Date.today, @books[book_index], @people[person_index])
    puts 'Rental created successfully'
    rental
  end

  def list_rentals
    print 'ID of person: '
    person_id = read_integer
    person = @people.detect { |candidate| candidate.id == person_id }

    if person.nil?
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found'
      return
    end

    person.rentals.each { |rental| puts "#{rental.date} - #{rental.book.title}" }
  end

  private

  def read_input
    gets.to_s.strip
  end

  def read_integer
    Integer(read_input, 10, exception: false)
  end

  def read_age
    age = read_integer
    return age if age && age >= 0

    puts 'Invalid age'
    nil
  end

  def read_permission
    case read_input.upcase
    when 'Y', 'YES' then true
    when 'N', 'NO' then false
    else
      puts 'Invalid response, parent permission set to No'
      false
    end
  end

  def valid_indices?(person_index, book_index)
    return false if person_index.nil? || book_index.nil?

    person_index.between?(0, @people.length - 1) &&
      book_index.between?(0, @books.length - 1)
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
  end
end

class Decorator < Nameable
  attr_accessor :nameable

  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  MAX_LENGTH = 10

  def correct_name
    super.to_s[0, MAX_LENGTH]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_accessor :date
  attr_reader :book, :person

  def initialize(date, book, person)
    @date   = date
    @book   = book
    @person = person
    book.rentals << self
    person.rentals << self
  end
end

class Book
  attr_accessor :title, :author
  attr_reader :rentals

  def initialize(title, author)
    @title   = title
    @author  = author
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
    @label    = label
    @students = []
  end

  def add_student(student)
    student.classroom = self
  end
end

class Person < Nameable
  DEFAULT_NAME = 'Unknown'.freeze
  ADULT_AGE = 18

  attr_reader :id, :name, :age, :parent_permission, :rentals

  @last_id = 0

  def self.next_id
    @last_id += 1
  end

  def initialize(name = DEFAULT_NAME, age = 0, parent_permission: true)
    super()
    @id = Person.next_id
    @name = normalize_name(name)
    @age = normalize_age(age)
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
  end

  def id=(value)
    @id = Integer(value)
  end

  def name=(value)
    @name = normalize_name(value)
  end

  def age=(value)
    @age = normalize_age(value)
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
    @age >= ADULT_AGE
  end

  def normalize_name(value)
    text = value.to_s
    text.strip.empty? ? DEFAULT_NAME : text
  end

  def normalize_age(value)
    parsed = if value.is_a?(String)
               Integer(value.strip, 10, exception: false)
             else
               Integer(value, exception: false)
             end
    parsed && parsed.positive? ? parsed : 0
  end

  def normalize_permission(value)
    %w[true y yes].include?(value.to_s.strip.downcase)
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom = nil, name = DEFAULT_NAME, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom.students.delete(self) if @classroom && !@classroom.equal?(room)
    @classroom = room
    return if room.nil?

    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization = nil, name = DEFAULT_NAME)
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end