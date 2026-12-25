require 'date'

class App
  attr_accessor :books, :people, :rentals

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

    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |human|
      puts "[#{human.class}] ID: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = gets&.chomp&.strip
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid choice. Please enter 1 for Student or 2 for Teacher.'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp&.strip
    print 'Age: '
    ag = parse_age(gets)
    print 'Has parent permission? [Y/N]: '
    perm = parse_permission(gets)
    stu = Student.new(ag, nil, nm, parent_permission: perm)
    @people << stu
    puts 'Student created successfully'
    stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp&.strip
    print 'Age: '
    ag = parse_age(gets)
    print 'Specialization: '
    spec = gets&.chomp&.strip || ''
    t = Teacher.new(ag, spec, nm)
    @people << t
    puts 'Teacher created successfully'
    t
  end

  def create_book
    print 'Title: '
    title = gets&.chomp&.strip || ''
    print 'Author: '
    author = gets&.chomp&.strip || ''
    book = Book.new(title, author)
    @books << book
    puts 'Book created successfully'
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'Books and people are required to create a rental'
      return
    end

    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index(gets)

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(gets)

    unless valid_indices?(pi, bi)
      puts 'Invalid selection. Rental could not be created.'
      return
    end

    rental = Rental.new(Date.today, @books[bi], @people[pi])
    @rentals << rental
    puts 'Rental created successfully'
    rental
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp&.strip
    unless pid_input && pid_input.match?(/\A\d+\z/)
      puts 'Invalid person ID'
      return
    end

    pid = pid_input.to_i
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end

    if p_obj.rentals.empty?
      puts 'No rentals found for this person'
      return
    end

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) &&
      p_i >= 0 && p_i < @people.length &&
      b_i >= 0 && b_i < @books.length
  end

  def parse_index(input)
    str = input&.chomp&.strip
    return -1 unless str && str.match?(/\A-?\d+\z/)

    str.to_i
  end

  def parse_age(input)
    str = input&.chomp&.strip
    return 0 unless str && str.match?(/\A-?\d+\z/)

    val = str.to_i
    val.negative? ? 0 : val
  end

  def parse_permission(input)
    str = input&.chomp&.strip&.upcase
    case str
    when 'Y', 'YES'
      true
    when 'N', 'NO'
      false
    else
      puts 'Invalid input for parent permission. Defaulting to false.'
      false
    end
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} has not implemented method '#{__method__}'"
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
  def correct_name
    name = super.to_s
    name.length > 10 ? name[0...10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.to_s.capitalize
  end
end

class Rental
  attr_accessor :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    @book.rentals << self if @book && @book.respond_to?(:rentals) && !@book.rentals.include?(self)
    @person.rentals << self if @person && @person.respond_to?(:rentals) && !@person.rentals.include?(self)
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
    if date.is_a?(Person)
      Rental.new(person, self, date)
    else
      Rental.new(date, self, person)
    end
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(stud)
    return if stud.nil?

    @students << stud unless @students.include?(stud)
    stud.classroom = self unless stud.classroom == self
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    age, name = name, age if age.is_a?(String) && name.is_a?(Integer)
    @id = rand(1..1000)
    @age = sanitize_age(age)
    @name = sanitize_name(name)
    @parent_permission = sanitize_permission(parent_permission)
    @rentals = []
  end

  def age=(value)
    @age = sanitize_age(value)
  end

  def name=(value)
    @name = sanitize_name(value)
  end

  def parent_permission=(value)
    @parent_permission = sanitize_permission(value)
  end

  def can_use_services?
    of_age? || @parent_permission
  end

  def correct_name
    @name
  end

  def add_rental(book, date)
    if date.is_a?(Book)
      Rental.new(book, date, self)
    else
      Rental.new(date, book, self)
    end
  end

  private

  def of_age?
    @age >= 18
  end

  def sanitize_age(value)
    parsed = case value
             when Integer
               value
             when String
               value.strip.match?(/\A-?\d+\z/) ? value.strip.to_i : 0
             when Numeric
               value.to_i
             else
               0
             end
    parsed.negative? ? 0 : parsed
  end

  def sanitize_name(value)
    str = value.to_s.strip
    str.empty? ? 'Unknown' : str
  end

  def sanitize_permission(value)
    case value
    when true, false
      value
    when String
      %w[y yes true].include?(value.strip.downcase)
    else
      !!value
    end
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    return if @classroom == room

    @classroom.students.delete(self) if @classroom
    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age = 0, specialization = '', name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end