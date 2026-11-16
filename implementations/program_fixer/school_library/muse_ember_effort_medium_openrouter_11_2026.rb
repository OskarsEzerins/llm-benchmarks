require 'date'

class App
  def initialize
    @books = []
    @people = []
  end

  def list_books
    puts 'No books available' if @books.empty?
    @books.each do |bk|
      puts "Title: #{bk.title}, Author: #{bk.author}"
    end
  end

  def list_people
    puts 'No one has registered' if @people.empty?
    @people.each do |human|
      puts "[#{human.class}] ID: #{human.id}, Name: #{human.name}, Age: #{human.age}"
    end
  end

  def create_person
    print 'Do you want to create a student (1) or a teacher (2)? [Input the number]: '
    choice = gets&.chomp&.strip
    if choice == '1'
      create_student
    elsif choice == '2'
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
    ag = gets&.chomp
    ag_int = ag.to_i
    ag_int = 0 if ag_int.negative?
    print 'Has parent permission? [Y/N]: '
    perm = gets&.chomp
    perm_bool = perm && %w[Y y].include?(perm.strip)
    stu = Student.new(ag_int, nil, nm, parent_permission: perm_bool)
    @people << stu
    puts 'Student created successfully'
  end

  def create_teacher
    print 'Name: '
    nm = gets&.chomp
    nm = 'Unknown' if nm.nil? || nm.strip.empty?
    print 'Age: '
    ag = gets&.chomp
    ag_int = ag.to_i
    ag_int = 0 if ag_int.negative?
    print 'Specialization: '
    spec = gets&.chomp
    spec = '' if spec.nil?
    t = Teacher.new(ag_int, spec, nm)
    @people << t
    puts 'Teacher created successfully'
  end

  def create_book
    print 'Title: '
    t = gets&.chomp
    t = 'Unknown' if t.nil? || t.strip.empty?
    print 'Author: '
    a = gets&.chomp
    a = 'Unknown' if a.nil? || a.strip.empty?
    @books << Book.new(t, a)
    puts 'Book created successfully'
  end

  def create_rental
    puts 'Select a book from the following list by number (not id):'
    @books.each_with_index { |b, i| puts "#{i}: #{b.title}" }
    bi_input = gets&.chomp
    bi = bi_input.to_i
    puts 'Select a person from the following list by number (not id):'
    @people.each_with_index { |p, i| puts "#{i}: #{p.name}" }
    pi_input = gets&.chomp
    pi = pi_input.to_i
    unless valid_indices?(pi, bi)
      puts 'Invalid selection'
      return
    end
    Rental.new(Date.today, @books[bi], @people[pi])
    puts 'Rental created successfully'
  end

  def list_rentals
    print 'ID of person: '
    pid_input = gets&.chomp
    pid = pid_input.to_i
    p_obj = @people.detect { |pr| pr.id == pid }
    if p_obj.nil?
      puts 'Person not found'
      return
    end
    if p_obj.rentals.empty?
      puts 'No rentals found for this person'
    else
      p_obj.rentals.each { |r| puts "#{r.date} - #{r.book.title}" }
    end
  end

  private

  def valid_indices?(p_i, b_i)
    p_i.is_a?(Integer) && b_i.is_a?(Integer) &&
      p_i >= 0 && p_i < @people.length &&
      b_i >= 0 && b_i < @books.size
  end
end

class Nameable
  def correct_name
    raise NotImplementedError, "Nameable has not implemented method 'correct_name'"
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
    name = super
    name = '' if name.nil?
    name.length > 10 ? name[0, 10] : name
  end
end

class CapitalizeDecorator < Decorator
  def correct_name
    name = super
    name = '' if name.nil?
    name.capitalize
  end
end

class Rental
  attr_reader :date, :book, :person

  def initialize(date, book, person)
    @date = date
    @book = book
    @person = person
    book.rentals << self if book && book.rentals && !book.rentals.include?(self)
    person.rentals << self if person && person.rentals && !person.rentals.include?(self)
  end
end

class Book
  attr_reader :title, :author, :rentals

  def initialize(title, author)
    @title = title.nil? || title.to_s.strip.empty? ? 'Unknown' : title
    @author = author.nil? || author.to_s.strip.empty? ? 'Unknown' : author
    @rentals = []
  end

  def add_rental(person, date)
    Rental.new(date, self, person)
  end
end

class Classroom
  attr_accessor :label, :students

  def initialize(label)
    @label = label.nil? || label.to_s.strip.empty? ? 'Unknown' : label
    @students = []
  end

  def add_student(stud)
    return if stud.nil?
    @students << stud unless @students.include?(stud)
    stud.classroom = self
  end
end

class Person < Nameable
  attr_accessor :id, :name, :age, :rentals, :parent_permission

  @@next_id = 1

  def initialize(name = 'Unknown', age = 0, parent_permission: true)
    @id = @@next_id
    @@next_id += 1
    @name = name.nil? || name.to_s.strip.empty? ? 'Unknown' : name
    age_int = age.nil? ? 0 : age.to_i
    age_int = 0 if age_int.negative?
    @age = age_int
    @parent_permission = if parent_permission.nil?
                             true
                           elsif parent_permission.is_a?(String)
                             %w[y yes true].include?(parent_permission.strip.downcase)
                           else
                             !!parent_permission
                           end
    @rentals = []
    id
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
  attr_accessor :classroom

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
    return if room.nil?
    room.students ||= []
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