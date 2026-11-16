require 'date'

class App
  attr_accessor :books, :people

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
      puts "[#{human.class}] id: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Student(1) or Teacher(2)? '
    choice = gets&.chomp
    case choice
    when '1'
      create_student
    when '2'
      create_teacher
    else
      puts 'Invalid option'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = gets&.chomp
    print 'Parent permission? '
    perm = gets&.chomp
    has_permission = !perm.nil? && %w[Y YES TRUE].include?(perm.strip.upcase)
    stu = Student.new(ag.to_i, nil, nm, parent_permission: has_permission)
    @people << stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    print 'Age: '
    ag = gets&.chomp
    print 'Specialization: '
    spec = gets&.chomp
    t = Teacher.new(ag.to_i, spec, nm)
    @people << t
  end

  def create_book
    print 'Title: '
    t = gets&.chomp
    print 'Author: '
    a = gets&.chomp
    @books << Book.new(t, a)
  end

  def create_rental
    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi = parse_index(gets)
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi = parse_index(gets)
    return puts 'Invalid selection' unless valid_indices?(pi, bi)

    Rental.new(Date.today, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid = gets&.chomp.to_i
    p_obj = @people.detect { |pr| pr.id == pid }
    return puts 'Person not found' unless p_obj

    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def parse_index(input)
    str = input.to_s.strip
    return -1 unless str.match?(/\A-?\d+\z/)

    str.to_i
  end

  def valid_indices?(p_i, b_i)
    return false unless p_i.is_a?(Integer) && b_i.is_a?(Integer)

    p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.size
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
    super.to_s[0..9]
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
    @book.rentals << self if @book && !@book.rentals.include?(self)
    @person.rentals << self if @person && !@person.rentals.include?(self)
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

  def add_student(stud)
    @students << stud unless @students.include?(stud)
    stud.classroom = self
  end
end

class Person < Nameable
  attr_reader :id, :name, :age, :parent_permission, :rentals

  def initialize(age = 0, name = 'Unknown', parent_permission: true)
    super()
    age, name = name, age if age.is_a?(String) && !age.strip.match?(/\A-?\d+\z/) && name.is_a?(Integer)
    @id = rand(1..1000)
    self.name = name
    self.age = age
    self.parent_permission = parent_permission
    @rentals = []
  end

  def id=(value)
    @id = value.is_a?(Integer) ? value : value.to_i
  end

  def name=(value)
    @name = value.nil? || value.to_s.strip.empty? ? 'Unknown' : value.to_s
  end

  def age=(value)
    parsed = value.respond_to?(:to_i) ? value.to_i : 0
    @age = parsed.negative? ? 0 : parsed
  end

  def parent_permission=(value)
    @parent_permission = if [true, false].include?(value)
                           value
                         elsif value.is_a?(String)
                           %w[Y YES TRUE].include?(value.strip.upcase)
                         else
                           false
                         end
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

  def of_age?
    @age >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age = 0, classroom = nil, name = 'Unknown', parent_permission: true)
    super(age, name, parent_permission: parent_permission)
    self.classroom = classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    room.students << self if room && !room.students.include?(self)
  end

  alias assign_classroom classroom=
end

class Teacher < Person
  attr_accessor :specialization

  def initialize(age = 0, specialization = nil, name = 'Unknown', parent_permission: true)
    age, name = name, age if age.is_a?(String) && !age.strip.match?(/\A-?\d+\z/) && name.is_a?(Integer)
    super(age, name, parent_permission: parent_permission)
    @specialization = specialization
  end

  def can_use_services?
    true
  end
end