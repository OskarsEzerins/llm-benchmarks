require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
  end
end

class Decorator < Nameable
  attr_reader :nameable

  def initialize(nameable)
    super()
    @nameable = nameable
  end

  def correct_name
    @nameable.correct_name
  end
end

class TrimmerDecorator < Decorator
  def correct_name
    name = super()
    name.is_a?(String) ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super()
    name.is_a?(String) ? name.capitalize : name
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals
  attr_reader :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    super()
    @id = Random.rand(1..1000)
    @name = normalize_name(name)
    @age = normalize_age(age)
    @parent_permission = normalize_permission(parent_permission)
    @rentals = []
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

  def normalize_name(name)
    text = name.to_s
    text.strip.empty? ? 'Unknown' : text
  end

  def normalize_age(age)
    if age.is_a?(Integer)
      age >= 0 ? age : 0
    elsif age.is_a?(String) && age.strip.match?(/\A-?\d+\z/)
      number = age.to_i
      number >= 0 ? number : 0
    else
      0
    end
  end

  def normalize_permission(value)
    return true if value == true
    return false if value.nil? || value == false

    %w[y yes true 1].include?(value.to_s.strip.downcase)
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    assign_classroom(classroom)
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    assign_classroom(room)
  end

  def assign_classroom(room)
    if @classroom && @classroom != room && @classroom.respond_to?(:students) && @classroom.students.is_a?(Array)
      @classroom.students.delete(self)
    end

    @classroom = room

    if room && room.respond_to?(:students)
      room.students = [] unless room.students.is_a?(Array)
      room.students << self unless room.students.include?(self)
    end
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name = 'Unknown')
    super(name, age, parent_permission: true)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class Book
  attr_accessor :title, :author, :rentals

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

    if book.respond_to?(:rentals)
      book.rentals = [] unless book.rentals.is_a?(Array)
      book.rentals << self
    end

    if person.respond_to?(:rentals)
      person.rentals = [] unless person.rentals.is_a?(Array)
      person.rentals << self
    end
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    @students << student unless @students.include?(student)
    student.assign_classroom(self) unless student.classroom == self
  end
end

class App
  def initialize
    @books = []
    @people = []
  end

  def list_books
    if @books.empty?
      puts 'No books available'
    else
      @books.each do |book|
        puts "Title: #{book.title}, Author: #{book.author}"
      end
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
    else
      @people.each do |person|
        puts "[#{person.class}] id: #{person.id}, Name: #{person.name}, Age: #{person.age}"
      end
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets.to_s.chomp.strip

    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    name = gets.to_s.chomp
    print 'Age: '
    age = gets.to_s.chomp
    print 'Parent permission? (Y/N) '
    permission = gets.to_s.chomp.strip.upcase

    unless %w[Y N].include?(permission)
      puts 'Invalid input, parent permission set to N'
    end

    parent_permission = permission == 'Y'
    student = Student.new(age, nil, name, parent_permission: parent_permission)
    @people << student
    puts 'Student created successfully'
    student
  end

  def create_teacher
    print 'Name: '
    name = gets.to_s.chomp
    print 'Age: '
    age = gets.to_s.chomp
    print 'Specialization: '
    specialization = gets.to_s.chomp

    teacher = Teacher.new(age, specialization, name)
    @people << teacher
    puts 'Teacher created successfully'
    teacher
  end

  def create_book
    print 'Title: '
    title = gets.to_s.chomp
    print 'Author: '
    author = gets.to_s.chomp

    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully'
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available to create a rental'
      return
    end

    puts 'Select a book from the following list by number:'
    @books.each_with_index do |book, index|
      puts "#{index}: Title: #{book.title}, Author: #{book.author}"
    end
    book_index = gets.to_s.to_i

    puts 'Select a person from the following list by number:'
    @people.each_with_index do |person, index|
      puts "#{index}: [#{person.class}] Name: #{person.name}, ID: #{person.id}"
    end
    person_index = gets.to_s.to_i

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
    person_id = gets.to_s.to_i
    person = @people.detect { |p| p.id == person_id }

    if person.nil?
      puts 'Person not found'
      return
    end

    if person.rentals.empty?
      puts 'No rentals found for this person'
    else
      person.rentals.each do |rental|
        puts "#{rental.date} - #{rental.book.title}"
      end
    end
  end

  private

  def valid_indices?(person_index, book_index)
    person_index >= 0 && person_index < @people.length &&
      book_index >= 0 && book_index < @books.length
  end
end