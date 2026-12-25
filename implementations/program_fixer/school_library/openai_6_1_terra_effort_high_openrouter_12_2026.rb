require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, 'Subclasses must implement correct_name'
  end
end

class Decorator < Nameable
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

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    student.classroom = self
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  @next_id = 0

  def self.next_id
    Person.instance_variable_set(
      :@next_id,
      Person.instance_variable_get(:@next_id).to_i + 1
    )
  end

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    # Also accept the common age-first form, Person.new(age, name).
    if name.is_a?(Integer) && (age.is_a?(String) || age.nil? || age == 0)
      name, age = age == 0 ? 'Unknown' : age, name
    end

    @id = Person.next_id
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def id=(value)
    parsed = if value.is_a?(Integer)
               value
             elsif value.is_a?(String) && value.strip.match?(/\A[+-]?\d+\z/)
               value.strip.to_i
             end
    @id = parsed unless parsed.nil?
  end

  def name=(value)
    @name = value.is_a?(String) && !value.strip.empty? ? value : 'Unknown'
  end

  def age=(value)
    parsed = if value.is_a?(Integer)
               value
             elsif value.is_a?(String) && value.strip.match?(/\A\d+\z/)
               value.strip.to_i
             else
               0
             end
    @age = [parsed, 0].max
  end

  def parent_permission=(value)
    @parent_permission = (value == true)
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
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    if @classroom && !@classroom.equal?(room)
      @classroom.students.delete(self)
    end

    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end

  def assign_classroom(room)
    self.classroom = room
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(name, age)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class App
  attr_reader :books, :people

  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |book|
      puts "title: #{book.title}, author: #{book.author}"
    end
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |person|
      puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
    end
  end

  def create_person
    print 'Student (1) or Teacher (2)? '
    choice = read_line

    case choice&.strip
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection'
      nil
    end
  end

  def create_student
    print 'Name: '
    name = read_line
    return nil if name.nil?

    print 'Age: '
    age = parse_nonnegative_integer(read_line)
    if age.nil?
      puts 'Invalid age'
      return nil
    end

    print 'Parent permission? (Y/N): '
    permission = read_line&.strip&.upcase
    unless %w[Y N].include?(permission)
      puts 'Invalid parent permission'
      return nil
    end

    student = Student.new(age, nil, name, parent_permission: permission == 'Y')
    @people << student
    puts 'Person created successfully'
    student
  end

  def create_teacher
    print 'Name: '
    name = read_line
    return nil if name.nil?

    print 'Age: '
    age = parse_nonnegative_integer(read_line)
    if age.nil?
      puts 'Invalid age'
      return nil
    end

    print 'Specialization: '
    specialization = read_line
    return nil if specialization.nil?

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Person created successfully'
    teacher
  end

  def create_book
    print 'Title: '
    title = read_line
    return nil if title.nil?

    print 'Author: '
    author = read_line
    return nil if author.nil?

    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully'
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'Books and people are required to create a rental'
      return nil
    end

    puts 'Select a book'
    @books.each_with_index do |book, index|
      puts "#{index}: #{book.title} by #{book.author}"
    end
    book_index = parse_nonnegative_integer(read_line)

    puts 'Select a person'
    @people.each_with_index do |person, index|
      puts "#{index}: [#{person.class}] #{person.name}"
    end
    person_index = parse_nonnegative_integer(read_line)

    unless valid_indices?(person_index, book_index)
      puts 'Invalid selection'
      return nil
    end

    print 'Date: '
    date = read_line
    date = Date.today if date.nil? || date.strip.empty?

    rental = Rental.new(date, @books[book_index], @people[person_index])
    puts 'Rental created successfully'
    rental
  end

  def list_rentals
    print 'ID of person: '
    id = parse_nonnegative_integer(read_line)
    person = @people.find { |entry| entry.id == id }

    unless person
      puts 'Person not found'
      return nil
    end

    puts 'No rentals found' if person.rentals.empty?
    person.rentals.each do |rental|
      puts "#{rental.date} - #{rental.book.title}"
    end
    person.rentals
  end

  private

  def read_line
    gets&.chomp
  end

  def parse_nonnegative_integer(value)
    return nil unless value.is_a?(String)

    value = value.strip
    return nil unless value.match?(/\A\d+\z/)

    value.to_i
  end

  def valid_indices?(person_index, book_index)
    person_index.is_a?(Integer) && book_index.is_a?(Integer) &&
      person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end
end