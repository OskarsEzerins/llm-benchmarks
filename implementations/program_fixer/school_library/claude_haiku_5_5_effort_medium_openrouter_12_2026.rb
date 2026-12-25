require 'date'

class Nameable
  def correct_name
    raise NotImplementedError, "#{self.class} must implement correct_name"
  end
end

class Decorator < Nameable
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
    super[0, 10]
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    super.capitalize
  end
end

class Person < Nameable
  @@id_counter = 0

  attr_accessor :name, :age
  attr_reader :id, :rentals, :parent_permission

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    super()
    @@id_counter += 1
    @id = @@id_counter
    @name = name.to_s.strip.empty? ? 'Unknown' : name.to_s
    @age = age.is_a?(Integer) ? age : (age.to_s.match?(/\A\d+\z/) ? age.to_s.to_i : 0)
    @parent_permission = parent_permission == true
    @rentals = []
  end

  def can_use_services?
    of_age? || parent_permission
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

  def initialize(age, classroom, name, parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    room.students << self unless room.students.include?(self)
  end
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age, specialization, name)
    super(name, age, parent_permission: true)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end

class Classroom
  attr_accessor :label
  attr_reader :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(stud)
    @students << stud unless @students.include?(stud)
    stud.classroom = self
  end
end

class Book
  attr_reader :title, :author, :rentals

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
    book.rentals << self
    person.rentals << self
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
      return
    end

    @books.each do |bk|
      puts "title: #{bk.title}, author: #{bk.author}"
    end
  end

  def list_people
    if @people.empty?
      puts 'No one has registered'
      return
    end

    @people.each do |human|
      puts "[#{human.class}] id: #{human.id}, Name: #{human.correct_name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(3) or Teacher(1)? '
    choice = gets.to_s.strip
    case choice
    when '3' then create_student
    when '1' then create_teacher
    else puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    nm = gets.to_s.strip

    print 'Age: '
    age = parse_age(gets)
    if age.nil?
      puts 'Invalid age'
      return
    end

    print 'Parent permission? (Y/N) '
    perm = gets.to_s.strip.upcase == 'Y'

    stu = Student.new(age, nil, nm, parent_permission: perm)
    @people << stu
    stu
  end

  def create_teacher
    print 'Name: '
    nm = gets.to_s.strip

    print 'Age: '
    age = parse_age(gets)
    if age.nil?
      puts 'Invalid age'
      return
    end

    print 'Specialization: '
    spec = gets.to_s.strip

    t = Teacher.new(age, spec, nm)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    t = gets.to_s.strip
    print 'Author: '
    a = gets.to_s.strip
    book = Book.new(t, a)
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
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    print 'Book index: '
    bi = parse_index(gets)

    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    print 'Person index: '
    pi = parse_index(gets)

    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return
    end

    Rental.new(Date.today.to_s, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid = parse_index(gets)
    p_obj = pid.nil? ? nil : @people.detect { |pr| pr.id == pid }

    if p_obj.nil?
      puts 'Person not found'
      return
    end

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def parse_age(input)
    str = input.to_s.strip
    return nil unless str.match?(/\A\d+\z/)

    str.to_i
  end

  def parse_index(input)
    str = input.to_s.strip
    return nil unless str.match?(/\A\d+\z/)

    str.to_i
  end

  def valid_indices?(p_i, b_i)
    return false if p_i.nil? || b_i.nil?

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end