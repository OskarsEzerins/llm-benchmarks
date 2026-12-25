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
    choice = gets&.chomp&.strip
    return if choice.nil? || choice.empty?

    case choice.downcase
    when '1', '3', 'student', 's'
      create_student
    when '2', 'teacher', 't'
      create_teacher
    else
      puts 'Invalid selection'
    end
  end

  def create_student
    print 'Name: '
    nm = gets&.chomp
    nm = 'Unknown' if nm.nil? || nm.strip.empty?
    print 'Age: '
    ag_raw = gets&.chomp
    ag = begin
      Integer(ag_raw)
    rescue StandardError
      ag_raw.to_i
    end
    ag = 0 if ag.negative?
    print 'Parent permission? [Y/N]: '
    perm_raw = gets&.chomp&.strip&.downcase
    perm = case perm_raw
           when 'y', 'yes', 'true'
             true
           when 'n', 'no', 'false'
             false
           else
             false
           end
    stu = Student.new(ag, nil, nm.strip, parent_permission: perm)
    @people << stu
    stu
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    nm = 'Unknown' if nm.nil? || nm.strip.empty?
    print 'Age: '
    ag_raw = gets&.chomp
    ag = begin
      Integer(ag_raw)
    rescue StandardError
      ag_raw.to_i
    end
    ag = 0 if ag.negative?
    print 'Specialization: '
    spec = gets&.chomp
    spec = '' if spec.nil?
    t = Teacher.new(ag, spec.strip, nm.strip)
    @people << t
    t
  end

  def create_book
    print 'Title: '
    t = gets&.chomp
    t = '' if t.nil?
    print 'Author: '
    a = gets&.chomp
    a = '' if a.nil?
    book = Book.new(t.strip, a.strip)
    @books << book
    book
  end

  def create_rental
    if @books.empty? || @people.empty?
      puts 'No books or people available'
      return nil
    end
    puts 'Select a book'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi_raw = gets&.chomp
    bi = bi_raw.to_i
    puts 'Select person'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi_raw = gets&.chomp
    pi = pi_raw.to_i

    unless valid_indices?(pi, bi)
      puts 'Invalid index'
      return nil
    end
    Rental.new(Date.today.to_s, @books[bi], @people[pi])
  end

  def list_rentals
    print 'ID of person: '
    pid_raw = gets&.chomp
    return if pid_raw.nil?

    pid = pid_raw.to_i
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
  end

  private

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) && p_i >= 0 && p_i < @people.length && b_i >= 0 && b_i < @books.length
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, 'Nameable is abstract and correct_name must be implemented'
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
    name = super
    return '' if name.nil?

    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    return '' if name.nil? || name.empty?

    name.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && book.respond_to?(:rentals) && book.rentals
    person.rentals << self if person && person.respond_to?(:rentals) && person.rentals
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

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label = label
    @students = []
  end

  def add_student(student)
    return if student.nil?

    @students << student unless @students.include?(student)
    student.classroom = self if student.respond_to?(:classroom=)
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  @@next_id = 1

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = @@next_id
    @@next_id += 1
    @name = name.nil? || (name.respond_to?(:empty?) && name.empty?) ? 'Unknown' : name
    @age = age.is_a?(Integer) ? (age.negative? ? 0 : age) : age.to_i
    @age = 0 if @age.negative?
    @parent_permission = parent_permission == true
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
    @age.to_i >= 18
  end
end

class Student < Person
  attr_reader :classroom

  def initialize(age, classroom, name = 'Unknown', parent_permission: true)
    super(name, age, parent_permission: parent_permission)
    @classroom = nil
    self.classroom = classroom if classroom
  end

  def play_hooky
    '╰(°▽°)╯'
  end

  def classroom=(room)
    @classroom = room
    if room && room.respond_to?(:students) && room.students && !room.students.include?(self)
      room.students << self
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